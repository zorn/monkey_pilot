:ok = MonkeyPilot.TestDataFolder.create_template!()
# The suite that drives the real browser. See docs/browser-tests.md.
# The computer can be busy, and a longer wait costs nothing when a message comes.
ExUnit.start(exclude: [:browser], assert_receive_timeout: 1_000)
