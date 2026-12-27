defmodule MonkeyPilot.Config.RuntimeTest do
  use ExUnit.Case, async: true

  @runtime_config Path.expand("../../config/runtime.exs", __DIR__)

  @print_port """
  [path, env] = System.argv()
  config = Config.Reader.read!(path, env: String.to_atom(env))
  IO.write(config[:monkey_pilot][MonkeyPilotWeb.Endpoint][:http][:port])
  """

  describe "the port in dev" do
    @describetag :tmp_dir

    test "comes from the worktree's .env.worktree", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, worktree_env: "PORT=14123\n") == "14123"
    end

    test "comes from the shell when PORT is set there too", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, worktree_env: "PORT=14123\n", shell_port: "4999") == "4999"
    end

    test "comes from .env.worktree when the shell's PORT is empty", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, worktree_env: "PORT=14123\n", shell_port: "") == "14123"
    end

    test "is 4140 without a .env.worktree or a shell PORT", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, []) == "4140"
    end

    test "is found among blank lines, comments, and other values", %{tmp_dir: tmp_dir} do
      worktree_env = "# PORT=1\n\nnot a setting\nOTHER_PORT=2\nPORT=14123\n"

      assert port(tmp_dir, worktree_env: worktree_env) == "14123"
    end

    test "is 4140 when .env.worktree leaves PORT empty", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, worktree_env: "PORT=\nOTHER=1\n") == "4140"
    end
  end

  describe "the port in test" do
    @describetag :tmp_dir

    test "ignores a .env.worktree", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, env: :test, worktree_env: "PORT=14123\n") == "4140"
    end
  end

  describe "the port in prod" do
    @describetag :tmp_dir

    test "comes from the shell", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, env: :prod, shell_port: "4999") == "4999"
    end

    test "ignores a .env.worktree", %{tmp_dir: tmp_dir} do
      assert port(tmp_dir, env: :prod, worktree_env: "PORT=14123\n") == "4140"
    end
  end

  # Evaluates a copy of `config/runtime.exs` in its own checkout folder and its
  # own OS process, so a test never changes this process's `PORT`.
  defp port(checkout, opts) do
    config_path = Path.join(checkout, "config/runtime.exs")
    File.mkdir_p!(Path.dirname(config_path))
    File.cp!(@runtime_config, config_path)

    if worktree_env = opts[:worktree_env] do
      File.write!(Path.join(checkout, ".env.worktree"), worktree_env)
    end

    command = ["elixir", "-e", @print_port, config_path, Atom.to_string(opts[:env] || :dev)]

    # Set through `env`, because `System.cmd/3` unsets a variable given as "".
    shell_port = if opts[:shell_port], do: ["PORT=#{opts[:shell_port]}"], else: []

    # The prod config raises without a secret.
    env = [{"PORT", nil}, {"SECRET_KEY_BASE", "unused"}]

    # Errors go to the terminal, so a warning can't change the output.
    {output, status} = System.cmd("env", shell_port ++ command, env: env)

    assert status == 0
    output
  end
end
