defmodule MonkeyPilot.DataFolder.Location do
  @moduledoc """
  Decides which data folder a build of MonkeyPilot uses.

  A copy run from source and a development build get a folder of their own, and
  both refuse the installed app's folder. See
  [ADR 0006](0006-real-data-needs-a-release.md).
  """

  @installed_name "MonkeyPilot"
  @development_name "MonkeyPilot Dev"

  @type options() :: %{
          required(:platform_folder) => Path.t(),
          optional(:override) => String.t() | nil,
          optional(:checkout) => Path.t() | nil,
          optional(:official_release) => boolean()
        }

  @doc """
  The platform's folder for the data that apps keep for one user, such as
  `~/Library/Application Support` on macOS.
  """
  @spec platform_folder() :: Path.t()
  def platform_folder do
    :user_data |> :filename.basedir(@installed_name) |> to_string() |> Path.dirname()
  end

  @spec locate(options()) :: {:ok, Path.t()} | {:error, String.t()}
  def locate(%{platform_folder: platform_folder} = options) do
    installed = Path.join(platform_folder, @installed_name)
    checkout = options[:checkout]
    # A copy run from source is never a release, even with the flag set.
    official_release? = options[:official_release] == true and is_nil(checkout)

    path =
      cond do
        options[:override] not in [nil, ""] -> Path.expand(options[:override])
        official_release? -> installed
        checkout -> Path.join(checkout, "data")
        true -> Path.join(platform_folder, @development_name)
      end

    if official_release? or not inside?(path, installed),
      do: {:ok, path},
      else: {:error, refusal(path, installed)}
  end

  defp refusal(path, installed) do
    """
    MonkeyPilot can't use the data folder #{path}, because the installed app keeps its real \
    data in #{installed}, and only an official release may open that. This copy is a \
    development build. Point MONKEY_PILOT_DATA_DIR at another folder, or unset it.\
    """
  end

  # Compares the files themselves and not only their paths, because a link or
  # another capitalization can lead to the same folder.
  defp inside?(path, folder) do
    folder_identity = identity(folder)
    path |> with_parents() |> Enum.any?(&(identity(&1) == folder_identity))
  end

  defp with_parents(path) do
    case Path.dirname(path) do
      ^path -> [path]
      parent -> [path | with_parents(parent)]
    end
  end

  # A folder that does not exist yet has no identity of its own, so it is named
  # by its nearest parent that exists and the rest of the path. macOS ignores
  # capitalization by default, so the rest does too.
  defp identity(path, missing \\ []) do
    case File.stat(path) do
      # Windows has no inodes.
      {:ok, %File.Stat{inode: 0}} -> {String.downcase(path), missing}
      {:ok, %File.Stat{inode: inode, major_device: device}} -> {{device, inode}, missing}
      {:error, _reason} -> identity_from_parent(path, missing)
    end
  end

  defp identity_from_parent(path, missing) do
    case Path.dirname(path) do
      ^path -> {path, missing}
      parent -> identity(parent, [String.downcase(Path.basename(path)) | missing])
    end
  end
end
