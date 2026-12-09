# Captures the phone-size screenshots for docs/demo (see docs/demo/README.md).
#
#   bin/rails nest_quest:demo_user        # prints EMAIL= and PASSWORD=
#   PORT=4000 EMAIL=... PASSWORD=... ruby script/demo/capture.rb
#
# Needs the dev server running and Chrome. Writes docs/demo/screens/*.png.
require "selenium-webdriver"
require "fileutils"

BASE = "http://localhost:#{ENV.fetch('PORT', 4000)}"
OUT = File.expand_path("../../docs/demo/screens", __dir__)
FileUtils.mkdir_p(OUT)

opts = Selenium::WebDriver::Chrome::Options.new
%w[--headless=new --no-sandbox --disable-gpu --window-size=390,844 --force-device-scale-factor=2].each { |a| opts.add_argument(a) }
d = Selenium::WebDriver.for(:chrome, options: opts)
d.manage.window.resize_to(390, 844)
wait = Selenium::WebDriver::Wait.new(timeout: 20)

shot = ->(name) { sleep 1.3; d.save_screenshot(File.join(OUT, "#{name}.png")); puts "captured #{name}" }
go = ->(path) { d.navigate.to "#{BASE}#{path}"; sleep 1.6 }
# Native clicks get dropped by headless Chrome now and then; a JS click is steadier.
click = lambda do |css, text|
  d.execute_script(<<~JS, css, text)
    const els = [...document.querySelectorAll(arguments[0])].filter(e => e.textContent.trim().includes(arguments[1]) || (e.getAttribute('aria-label') || '').includes(arguments[1]));
    if (!els[0]) throw new Error('missing ' + arguments[1]);
    els[0].click();
  JS
end
exists = ->(css) { d.execute_script("return !!document.querySelector(arguments[0])", css) }
login = lambda do |email, password|
  d.manage.delete_all_cookies # leave the "visitor" session behind
  go.("/login")
  wait.until { d.find_elements(css: "input[type=email]").any? }
  d.find_element(css: "input[type=email]").send_keys(email)
  d.find_element(css: "input[type=password]").send_keys(password)
  d.find_element(css: "button[type=submit]").click
  wait.until { !d.current_url.include?("/login") }
  sleep 1
end

begin
  # --- the sales pitch and the first-run setup, as a brand-new visitor -------
  go.("/"); shot.("01-welcome-landing")
  go.("/signup")
  wait.until { d.find_elements(css: "input[type=email]").any? }
  d.find_element(css: "input[type=email]").send_keys("visitor#{Time.now.to_i}@example.com")
  d.find_elements(css: "input[type=password]").each { |i| i.send_keys("password123") }
  d.find_element(css: "button[type=submit]").click
  wait.until { d.current_url.include?("/welcome") }
  go.("/welcome/rooms")
  %w[Kitchen Bathroom Bedroom Living].each { |room| d.execute_script("const li=[...document.querySelectorAll('li')].find(l=>l.querySelector('strong')&&l.querySelector('strong').textContent.startsWith(arguments[0])); li.querySelector('button').click()", room) }
  click.("button", "More Bedroom rooms")
  sleep 0.5
  # Scroll so several rooms show at once, some included and some not.
  d.execute_script("window.scrollTo(0, 372)"); shot.("02-choose-rooms")
  click.("button", "Next: choose chores"); wait.until { d.page_source.include?("Which chores") }
  d.execute_script("window.scrollTo(0, 260)"); shot.("03-choose-chores")
  exit if ENV["ONLY"] == "setup" # just the first-run screens (no demo household needed)

  # --- everyday use, as the seeded demo household ----------------------------
  login.(ENV.fetch("EMAIL"), ENV.fetch("PASSWORD"))
  go.("/"); click.("button", "Dismiss") rescue nil; shot.("04-today-first-step")
  click.("button", "Start with 2 minutes"); sleep 0.6
  click.("button", "Break it into tiny steps"); sleep 1; shot.("05-tiny-steps")
  d.action.send_keys(:escape).perform; sleep 0.5

  go.("/")
  click.("button", "Open it") rescue nil
  sleep 1
  d.execute_script("window.scrollTo(0, 820)"); shot.("07-lucky-and-stack")

  # Stack the combo into a boss battle now, while its quick chores are still on the board.
  click.("button", "Fight them as a boss battle") rescue nil
  sleep 2.2; shot.("10-boss-battle") if d.current_url.include?("/battles/")

  # Win a few quests until the bird finds a surprise (it is random), for the screenshot.
  go.("/quests")
  captured = false
  12.times do |i|
    click.("button", "Done:") rescue break
    sleep 1.6
    if exists.(".surprise-card") || i == 11
      shot.("06-win-with-surprise"); captured = true
      break
    end
    click.("button", "That's enough for now") rescue click.("button", "Lovely") rescue nil
    sleep 0.8
  end
  puts "no surprise appeared; used the last win" unless captured
  click.("button", "That's enough for now") rescue click.("button", "Lovely") rescue nil

  go.("/blitz")
  d.execute_script("document.querySelector('section[aria-label=\"Choose your chores\"] h2').scrollIntoView(); window.scrollBy(0, -28)"); shot.("08-blitz-choose")
  click.("button", "Start the blitz"); sleep 1
  go.("/")
  d.execute_script("window.scrollTo(0, 0)"); shot.("09-blitz-pill-on-today")

  # The blitz lives in the browser; end it so its pill doesn't cover later screens.
  d.execute_script("localStorage.removeItem('nestquest:blitz'); window.dispatchEvent(new Event('nestquest:blitz-change'))")
  go.("/")
  go.("/sanctuary")
  d.execute_script("document.querySelector('section[aria-label=\"Your next treat\"]').scrollIntoView()"); shot.("11-cottage-next-treat")
  go.("/rewards"); d.execute_script("window.scrollTo(0, 560)"); shot.("12-rewards-with-purses")
  go.("/settings")
  d.execute_script("[...document.querySelectorAll('h2')].find(e=>e.textContent==='Household').scrollIntoView()"); shot.("13-household-purses")
  go.("/help"); shot.("14-help")
ensure
  d.quit
end
