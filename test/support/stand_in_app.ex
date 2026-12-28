defmodule MonkeyPilot.StandInApp do
  @moduledoc """
  A tiny target app in a Git repo of its own, which real commands start and reset.

  `./serve` answers at its `PORT` with the text in its `data` file, and starts a
  helper in another process group, as the asset watchers of a real app are.
  `./reset` puts `data` back to `fresh`. Set these before `./serve` to change it:

    * `SILENT=1` - it runs, but never answers
    * `STUBBORN=1` - it and its helper ignore a polite request to stop

  Every process ends by itself after a minute. A test fails when it leaves one
  running.
  """

  use Boundary, top_level?: true, deps: [MonkeyPilot.GitRepo]

  alias MonkeyPilot.GitRepo

  @serve """
  #!/usr/bin/perl
  use strict; use warnings; use IO::Socket::INET;
  $| = 1;
  $SIG{TERM} = 'IGNORE' if $ENV{STUBBORN};

  my $helper = fork();
  if (!$helper) { setpgrp(0, 0); alarm 60; sleep 1 while 1 }
  open my $pids, '>>', 'pids'; print $pids "$$\\n$helper\\n"; close $pids;
  print "Serving\\n";
  alarm 60;
  if ($ENV{SILENT}) { sleep 1 while 1 }

  my $server = IO::Socket::INET->new(
    LocalAddr => '127.0.0.1', LocalPort => $ENV{PORT}, Listen => 5, ReuseAddr => 1
  ) or die "Port $ENV{PORT} is in use\\n";
  while (1) {
    my $client = $server->accept or next;
    while (my $line = <$client>) { last if $line eq "\\r\\n" }
    open my $data, '<', 'data'; my $text = <$data>; close $data;
    print $client "HTTP/1.1 200 OK\\r\\nconnection: close\\r\\n\\r\\n$text";
    close $client;
  }
  """

  @reset """
  #!/bin/sh
  printf fresh > data
  """

  # As in a terminal that MonkeyPilot did not start.
  @env [{"MIX_ENV", nil}]

  @ports 20_000..44_999

  @type t() :: %{folder: Path.t(), port: :inet.port_number(), attrs: %{String.t() => String.t()}}

  @doc "Creates a stand-in app in the folder `path`, with the `attrs` of its target app."
  @spec create!(Path.t()) :: t()
  def create!(path) do
    folder = GitRepo.create!(path)
    script!(folder, "serve", @serve)
    script!(folder, "reset", @reset)
    File.write!(Path.join(folder, "data"), "old")
    File.write!(Path.join(folder, "pids"), "")
    port = free_port()
    ExUnit.Callbacks.on_exit(fn -> refute_left_running!(folder) end)

    %{
      folder: folder,
      port: port,
      attrs: %{
        "name" => Path.basename(folder),
        "folder" => folder,
        "url" => "http://localhost:#{port}",
        "expected_branch" => "main",
        "shell" => "sh",
        "start_command" => "PORT=#{port} ./serve",
        "reset_command" => "./reset"
      }
    }
  end

  defp script!(folder, name, text) do
    path = Path.join(folder, name)
    File.write!(path, text)
    File.chmod!(path, 0o755)
  end

  # The app takes its port much later, and the system could give a port of its own choice
  # to another program until then. These are below that range, no other test gets the same
  # one, and another test run probably begins elsewhere.
  defp free_port do
    start = :erlang.phash2(System.pid(), Range.size(@ports))
    number = start + System.unique_integer([:positive, :monotonic])
    port = Enum.at(@ports, rem(number, Range.size(@ports)))

    case :gen_tcp.listen(port, ip: {127, 0, 0, 1}) do
      {:ok, socket} ->
        :ok = :gen_tcp.close(socket)
        port

      {:error, _in_use} ->
        free_port()
    end
  end

  @doc "Starts `./serve` the way a developer would, without MonkeyPilot, until the test ends."
  @spec start_by_hand!(t()) :: :ok
  def start_by_hand!(%{folder: folder, port: port}) do
    command = "PORT=#{port} ./serve >/dev/null 2>&1 &"
    {_output, 0} = System.cmd("/bin/sh", ["-c", command], cd: folder, env: @env)
    ExUnit.Callbacks.on_exit(fn -> kill(running(folder)) end)
    wait_until(fn -> match?({:ok, _text}, read_page(port)) end)
  end

  @doc "Returns the text that the app answers with."
  @spec read_page(:inet.port_number()) :: {:ok, String.t()} | :error
  def read_page(port) do
    case Req.get("http://127.0.0.1:#{port}", retry: false) do
      {:ok, %{body: text}} -> {:ok, text}
      {:error, _reason} -> :error
    end
  end

  @doc "Lists the processes of `./serve` that run now, by process id."
  @spec running(Path.t()) :: [String.t()]
  def running(folder) do
    folder |> Path.join("pids") |> File.read!() |> String.split() |> Enum.filter(&alive?/1)
  end

  @doc "Force-kills processes."
  @spec kill([String.t()]) :: :ok
  def kill(pids) do
    Enum.each(pids, &System.cmd("kill", ["-KILL", &1], env: @env, stderr_to_stdout: true))
  end

  @doc "Waits up to 10 seconds for `fun` to return true."
  @spec wait_until((-> boolean()), non_neg_integer()) :: :ok
  def wait_until(fun, tries \\ 200) do
    cond do
      fun.() ->
        :ok

      tries == 0 ->
        raise "waited too long"

      true ->
        Process.sleep(50)
        wait_until(fun, tries - 1)
    end
  end

  defp alive?(pid) do
    {state, _status} = System.cmd("ps", ["-o", "stat=", "-p", pid], env: @env)
    String.trim(state) != "" and not String.starts_with?(state, "Z")
  end

  defp refute_left_running!(folder) do
    left = running(folder)
    kill(left)
    if left != [], do: raise("the test left stand-in processes running: #{inspect(left)}")
  end
end
