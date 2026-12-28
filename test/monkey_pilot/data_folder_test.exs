defmodule MonkeyPilot.DataFolderTest do
  use ExUnit.Case, async: true

  import TinyMaps

  alias MonkeyPilot.DataFolder
  alias MonkeyPilot.Repo
  alias MonkeyPilot.TestDataFolder

  @moduletag :tmp_dir

  # Stands in for the platform's per-user data folder, so no test comes near the
  # real one.
  setup ~M{tmp_dir} do
    platform_folder = Path.join(tmp_dir, "Application Support")
    File.mkdir_p!(platform_folder)
    ~M{platform_folder, installed: Path.join(platform_folder, "MonkeyPilot")}
  end

  describe "locate/1" do
    test "an official release uses the installed app's folder", ~M{platform_folder, installed} do
      assert DataFolder.locate(~M{platform_folder, official_release: true}) == {:ok, installed}
    end

    test "a packaged development build has a folder of its own", ~M{platform_folder} do
      assert DataFolder.locate(~M{platform_folder}) ==
               {:ok, Path.join(platform_folder, "MonkeyPilot Dev")}
    end

    test "a copy run from source keeps its data in its checkout", ~M{platform_folder, tmp_dir} do
      checkout = Path.join(tmp_dir, "checkout")

      assert DataFolder.locate(~M{platform_folder, checkout}) ==
               {:ok, Path.join(checkout, "data")}
    end

    test "the override wins in every build", ~M{platform_folder, tmp_dir} do
      override = Path.join(tmp_dir, "elsewhere")

      for build <- [%{}, %{official_release: true}, %{checkout: tmp_dir}] do
        assert DataFolder.locate(Map.merge(build, ~M{platform_folder, override})) ==
                 {:ok, override}
      end
    end

    test "an empty override counts as unset", ~M{platform_folder, installed} do
      assert DataFolder.locate(~M{platform_folder, official_release: true, override: ""}) ==
               {:ok, installed}
    end

    test "an official release may be pointed at the installed app's folder", context do
      ~M{platform_folder, installed} = context

      assert DataFolder.locate(%{
               platform_folder: platform_folder,
               official_release: true,
               override: installed
             }) ==
               {:ok, installed}
    end

    test "any other build refuses the installed app's folder and says why", context do
      ~M{platform_folder, installed, tmp_dir} = context

      for build <- [%{}, %{checkout: tmp_dir}, %{checkout: tmp_dir, official_release: true}] do
        assert {:error, reason} =
                 DataFolder.locate(Map.merge(build, ~M{platform_folder, override: installed}))

        assert reason =~ installed
        assert reason =~ "only an official release"
      end
    end

    test "the refusal sees through other spellings of the folder", context do
      ~M{platform_folder, installed, tmp_dir} = context
      link = Path.join(tmp_dir, "link")
      File.ln_s!(platform_folder, link)

      spellings = [
        installed <> "/",
        Path.join(platform_folder, "Other/../MonkeyPilot"),
        Path.join(platform_folder, "monkeypilot"),
        Path.join(link, "MonkeyPilot"),
        Path.join(installed, "inside")
      ]

      for override <- spellings do
        assert {:error, _reason} = DataFolder.locate(~M{platform_folder, override})
      end

      File.mkdir!(installed)
      direct_link = Path.join(tmp_dir, "direct link")
      File.ln_s!(installed, direct_link)

      for override <- [installed, Path.join(link, "MonkeyPilot"), direct_link] do
        assert {:error, _reason} = DataFolder.locate(~M{platform_folder, override})
      end
    end

    test "the refusal sees through a link to a folder inside it", context do
      ~M{platform_folder, installed, tmp_dir} = context
      File.mkdir_p!(Path.join(installed, "inside/deeper"))
      links = Path.join(tmp_dir, "links")
      File.mkdir!(links)

      targets = %{
        "to a folder" => Path.join(installed, "inside"),
        "to a missing folder" => Path.join(installed, "missing"),
        "relative" => "../Application Support/MonkeyPilot/inside",
        "to a link" => "to a folder",
        "up again" => "to a folder/deeper/.."
      }

      for {name, target} <- targets, do: File.ln_s!(target, Path.join(links, name))

      for name <- Map.keys(targets), rest <- ["", "new/data"] do
        override = links |> Path.join(name) |> Path.join(rest)
        assert {:error, _reason} = DataFolder.locate(~M{platform_folder, override}), override
      end
    end

    test "a link to any other folder is fine, and a circle of links ends", context do
      ~M{platform_folder, tmp_dir} = context
      File.mkdir!(Path.join(tmp_dir, "other"))
      File.ln_s!("other", Path.join(tmp_dir, "link"))
      File.ln_s!("circle", Path.join(tmp_dir, "circle"))

      for name <- ["link", "circle"] do
        override = Path.join(tmp_dir, name)
        assert DataFolder.locate(~M{platform_folder, override}) == {:ok, override}
      end
    end
  end

  describe "start_link/1" do
    test "a second copy that finds the folder locked does not start and says why", ~M{tmp_dir} do
      start_supervised!({DataFolder, new(tmp_dir)}, id: :first)

      assert {:error, {reason, _child}} =
               start_supervised({DataFolder, new(tmp_dir)}, id: :second)

      assert reason =~ "Another copy of MonkeyPilot is using the data folder #{tmp_dir}"
    end

    test "the folder can be opened again after it is closed", ~M{tmp_dir} do
      start_supervised!({DataFolder, new(tmp_dir)}, id: :first)
      :ok = stop_supervised(:first)

      assert {:ok, _pid} = start_supervised({DataFolder, new(tmp_dir)}, id: :second)
    end

    test "a lock left by a crash does not block the next launch", ~M{tmp_dir} do
      {port, os_pid} = start_other_copy(tmp_dir)

      assert {:error, {reason, _child}} = start_supervised({DataFolder, new(tmp_dir)})
      assert reason =~ "Another copy of MonkeyPilot"

      {_output, 0} = System.cmd("kill", ["-KILL", os_pid], env: [])
      assert_receive {^port, {:exit_status, _status}}, 5_000

      assert {:ok, _pid} = start_supervised({DataFolder, new(tmp_dir)})
    end

    test "a path that can't be a folder is an error, not a crash", ~M{tmp_dir} do
      path = Path.join(tmp_dir, "a file")
      File.write!(path, "")

      assert {:error, {reason, _child}} = start_supervised({DataFolder, new(path)})
      assert reason =~ "can't create its data folder #{path}"
    end
  end

  describe "a database that a newer MonkeyPilot used" do
    test "is refused as it is, and the user is told", ~M{tmp_dir} do
      path = Path.join(tmp_dir, "data")
      newer = Path.join(tmp_dir, "newer")
      older = Path.join(tmp_dir, "older")
      Enum.each([newer, older], &File.mkdir_p!/1)

      write_migration(newer, 1, "create table notes (body text)")
      File.cp!(Path.join(newer, "1_change1.exs"), Path.join(older, "1_change1.exs"))
      write_migration(newer, 3, "insert into notes values ('from the newer one')")
      open(path, newer)
      :ok = stop_supervised(path)

      # The older build has a migration of its own that did not run yet.
      write_migration(older, 2, "delete from notes")

      assert {:error, {reason, _child}} =
               start_supervised({DataFolder, new(path, migrations: older)})

      assert reason =~ "A newer MonkeyPilot has used the data folder #{path}"
      assert backups(path) == []

      open(path, newer)
      assert notes() == ["from the newer one"]
    end
  end

  describe "the backup before a migration" do
    setup ~M{tmp_dir} do
      migrations = Path.join(tmp_dir, "migrations")
      File.mkdir_p!(migrations)
      ~M{migrations, path: Path.join(tmp_dir, "data")}
    end

    test "a new database is migrated without one", ~M{path, migrations} do
      write_migration(migrations, 1, "create table notes (body text)")
      open(path, migrations)

      assert notes() == []
      assert backups(path) == []
    end

    test "holds the database as it was before the migration", ~M{path, migrations, tmp_dir} do
      write_migration(migrations, 1, "create table notes (body text)")
      open(path, migrations)
      Repo.query!("insert into notes values ('keep me')")
      :ok = stop_supervised(path)

      old_migrations = Path.join(tmp_dir, "old migrations")
      File.cp_r!(migrations, old_migrations)

      write_migration(migrations, 2, "delete from notes")
      open(path, migrations)
      assert notes() == []
      assert [backup] = backups(path)

      # Restores the backup the way a user would, by putting it in a data folder.
      restored = Path.join(tmp_dir, "restored")
      File.mkdir_p!(restored)
      File.cp!(backup, Path.join(restored, "monkey_pilot.db"))
      open(restored, old_migrations)
      assert notes() == ["keep me"]
    end

    test "is not made when there is nothing to migrate", ~M{path, migrations} do
      write_migration(migrations, 1, "create table notes (body text)")
      open(path, migrations)
      :ok = stop_supervised(path)
      open(path, migrations)

      assert backups(path) == []
    end

    test "stops the migration when it fails", ~M{path, migrations} do
      write_migration(migrations, 1, "create table notes (body text)")
      open(path, migrations)
      Repo.query!("insert into notes values ('keep me')")
      :ok = stop_supervised(path)

      write_migration(migrations, 2, "delete from notes")
      in_the_way = Path.join(path, "backups")
      File.write!(in_the_way, "")

      assert {:error, {reason, _child}} =
               start_supervised({DataFolder, new(path, migrations: migrations)})

      assert reason =~ "could not back it up first"

      File.rm!(in_the_way)
      File.rm!(Path.join(migrations, "2_change2.exs"))
      open(path, migrations)
      assert notes() == ["keep me"]
    end

    test "is named when the migration itself fails", ~M{path, migrations} do
      write_migration(migrations, 1, "create table notes (body text)")
      open(path, migrations)
      :ok = stop_supervised(path)
      write_migration(migrations, 2, "not sql")

      assert {:error, {reason, _child}} =
               start_supervised({DataFolder, new(path, migrations: migrations)})

      assert [backup] = backups(path)
      assert reason =~ "can't update its database"
      assert reason =~ backup
    end
  end

  describe "current/0" do
    test "raises in a process with no data folder" do
      assert_raise RuntimeError, ~r/has no :data_folder/, &DataFolder.current/0
      assert_raise RuntimeError, ~r/has no :data_folder/, fn -> Repo.query("select 1") end
    end

    test "is found by the processes that its owner starts", ~M{tmp_dir} do
      folder = new(tmp_dir)
      DataFolder.adopt(folder)

      task = Task.async(fn -> Task.await(Task.async(&DataFolder.current/0)) end)
      assert Task.await(task) == folder
    end
  end

  describe "broadcast/2" do
    test "reaches only the subscribers in the same data folder", ~M{tmp_dir} do
      ours = new(Path.join(tmp_dir, "ours"))
      theirs = new(Path.join(tmp_dir, "theirs"))

      DataFolder.adopt(ours)
      DataFolder.subscribe("runs")
      DataFolder.adopt(theirs)
      DataFolder.broadcast("runs", :from_theirs)
      DataFolder.adopt(ours)
      DataFolder.broadcast("runs", :from_ours)

      assert_receive :from_ours, 1_000
      refute_received :from_theirs
    end
  end

  # Without the app's own migrations, because opening two folders at the same time
  # would load those twice.
  defp new(path, options \\ []) do
    options = Keyword.put_new(options, :migrations, Path.join(path, "no migrations"))
    DataFolder.new(path, [repo: TestDataFolder.unique_repo()] ++ options)
  end

  defp open(path, migrations) do
    folder = new(path, migrations: migrations)
    start_supervised!({DataFolder, folder}, id: path)
    DataFolder.adopt(folder)
  end

  defp notes, do: List.flatten(Repo.query!("select body from notes").rows)

  defp backups(path), do: path |> Path.join("backups/*") |> Path.wildcard()

  defp write_migration(folder, version, sql) do
    File.write!(Path.join(folder, "#{version}_change#{version}.exs"), """
    defmodule MonkeyPilot.TestMigration#{System.unique_integer([:positive])} do
      use Ecto.Migration
      def up, do: execute(#{inspect(sql)})
    end
    """)
  end

  # A second program, because a crash has to end a whole copy of MonkeyPilot.
  defp start_other_copy(path) do
    script = """
    {:ok, _} = Application.ensure_all_started([:ecto_sql, :ecto_sqlite3])
    [path] = System.argv()
    migrations = Path.join(path, "no migrations")
    folder = MonkeyPilot.DataFolder.new(path, migrations: migrations)
    {:ok, _} = MonkeyPilot.DataFolder.start_link(folder)
    IO.puts("locked by " <> System.pid())
    # Ends with the test, which closes this input.
    IO.read(:line)
    """

    load_paths = Enum.flat_map(:code.get_path(), &["-pa", &1])

    port =
      Port.open({:spawn_executable, System.find_executable("elixir")}, [
        :binary,
        :exit_status,
        line: 1_000,
        args: load_paths ++ ["-e", script, path]
      ])

    assert_receive {^port, {:data, {:eol, "locked by " <> os_pid}}}, 20_000
    {port, os_pid}
  end
end
