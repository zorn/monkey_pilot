:ok = MonkeyPilot.TestDataFolder.create_template!()
# The suite that drives the real browser. See docs/browser-tests.md.
ExUnit.start(exclude: [:browser])
