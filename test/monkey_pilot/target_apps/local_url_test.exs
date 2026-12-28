defmodule MonkeyPilot.TargetApps.LocalURLTest do
  use ExUnit.Case, async: true

  alias MonkeyPilot.TargetApps

  for url <- [
        "http://localhost",
        "http://localhost:4000",
        "https://localhost:4001/",
        "http://LOCALHOST:4000",
        "HTTP://localhost:4000",
        "http://flick.localhost:4000",
        "http://127.0.0.1:4000",
        "http://127.8.9.10:4000",
        "http://[::1]:4000",
        "http://localhost:65535/admin?tab=users#top"
      ] do
    test "accepts #{url}" do
      assert TargetApps.local_url?(unquote(url))
    end
  end

  for {reason, urls} <- [
        {"another computer",
         [
           "https://example.com",
           "http://192.168.1.10:4000",
           "http://10.0.0.1",
           "http://128.0.0.1",
           "http://my-mac.local:4000",
           "http://[2001:db8::1]:4000"
         ]},
        {"a name that only looks local",
         [
           "http://localhost.example.com",
           "http://127.0.0.1.example.com",
           "http://notlocalhost:4000",
           "http://example.com/localhost",
           "http://example.com?host=localhost",
           "http://example.com#localhost",
           "http://.localhost:4000",
           "http://localhost.:4000"
         ]},
        {"a sign-in part, which can hide the real host",
         [
           "http://localhost@example.com",
           "http://localhost:4000@example.com",
           "http://user:@localhost:4000"
         ]},
        {"an address that programs read in different ways",
         [
           "http://example.com\\@localhost",
           "http://localhost\\@example.com",
           "http://0127.0.0.1",
           "http://127.1",
           "http://2130706433",
           "http://0x7f.0.0.1",
           "http://0.0.0.0:4000",
           "http://[::ffff:127.0.0.1]:4000",
           "http://local\thost:4000",
           "http://localhost:4000 http://example.com"
         ]},
        {"something other than a web address",
         [
           "",
           "localhost",
           "localhost:4000",
           "//localhost:4000",
           "http://",
           "http:localhost",
           "ftp://localhost",
           "file:///etc/hosts",
           "javascript:alert(1)"
         ]},
        {"an impossible port",
         ["http://localhost:0", "http://localhost:65536", "http://localhost:web"]}
      ],
      url <- urls do
    test "refuses #{reason}: #{inspect(url)}" do
      refute TargetApps.local_url?(unquote(url))
    end
  end
end
