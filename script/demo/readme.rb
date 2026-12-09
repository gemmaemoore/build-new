# Writes docs/demo/README.md from docs/demo/captions.yml and the screenshots.
#   ruby script/demo/readme.rb
require "yaml"

root = File.expand_path("../../docs/demo", __dir__)
captions = YAML.load_file(File.join(root, "captions.yml"))

lines = []
lines << "# Nest Quest: a quick tour"
lines << ""
lines << "*Defeat chaos. Build calm.* Nest Quest turns the work of running a home into a cosy fantasy adventure: real chores become tiny quests, wins earn coins and XP, and the coins buy a cottage and real-world rewards. It is built for people who find housework hard to start (busy parents, people with ADHD) and works kindly: nothing resets, nothing is lost, and every step is small."
lines << ""
lines << "**The 30-second version:** open *Today*, tap *Start with 2 minutes*, then *Done*. Everything else on this page is optional."
lines << ""
lines << "All screenshots are phone-sized, from a demo household. Prefer video? Watch the short highlights video: [`nest-quest-demo.webm`](nest-quest-demo.webm)."
lines << ""
captions.each_with_index do |c, i|
  lines << "## #{i + 1}. #{c['title']}"
  lines << ""
  lines << c["text"]
  lines << ""
  lines << "<img src=\"screens/#{c['file']}.png\" alt=\"#{c['title']}\" width=\"320\">"
  lines << ""
end
lines << "## Try it yourself"
lines << ""
lines << "```bash"
lines << "bin/setup"
lines << "PORT=4000 VITE_RUBY_PORT=4036 bin/dev      # then open http://localhost:4000"
lines << "```"
lines << ""
lines << "Sign up and follow the setup. The *Help* screen (bottom of the menu) has a getting-started checklist and answers to common questions."
lines << ""
lines << "## Re-making these screenshots and the video"
lines << ""
lines << "With the dev server running and Chrome installed:"
lines << ""
lines << "```bash"
lines << "bin/rails nest_quest:demo_user                         # prints EMAIL= and PASSWORD="
lines << "EMAIL=... PASSWORD=... ruby script/demo/capture.rb      # screenshots -> docs/demo/screens"
lines << "ruby script/demo/readme.rb                              # this page, from captions.yml"
lines << "ruby script/demo/record.rb                              # the short video, from the captions marked video: true"
lines << "```"
lines << ""
File.write(File.join(root, "README.md"), lines.join("\n"))
puts "wrote docs/demo/README.md (#{captions.size} screens)"
