# Nest Quest: a quick tour

*Defeat chaos. Build calm.* Nest Quest turns the work of running a home into a cosy fantasy adventure: real chores become tiny quests, wins earn coins and XP, and the coins buy a cottage and real-world rewards. It is built for people who find housework hard to start (busy parents, people with ADHD) and works kindly: nothing resets, nothing is lost, and every step is small.

**The 30-second version:** open *Today*, tap *Start with 2 minutes*, then *Done*. Everything else on this page is optional.

All screenshots are phone-sized, from a demo household. Prefer video? Watch the short highlights video: [`nest-quest-demo.webm`](nest-quest-demo.webm).

## 1. Defeat chaos. Build calm.

Nest Quest turns housework into tiny quests. Most take 2 to 5 minutes, and there are no streaks to lose.

<img src="screens/01-welcome-landing.png" alt="Defeat chaos. Build calm." width="320">

## 2. Tell it which rooms you have

Keep the rooms you have and remove the ones you don't. Select all rooms, or preload everything in one tap.

<img src="screens/02-choose-rooms.png" alt="Tell it which rooms you have" width="320">

## 3. Pick the chores you want

The usual housework is suggested for every room, with sensible frequencies. Tick a few, or select them all. Chosen chores are ready from today.

<img src="screens/03-choose-chores.png" alt="Pick the chores you want" width="320">

## 4. One thing, and one next step

Today shows a single small quest. The bird shows your next getting-started step, one at a time, so you always know where to start.

<img src="screens/04-today-first-step.png" alt="One thing, and one next step" width="320">

## 5. Stuck? Try tiny steps

Break any task into a short checklist, or just start with two minutes. Starting counts, even if you stop.

<img src="screens/05-tiny-steps.png" alt="Stuck? Try tiny steps" width="320">

## 6. Every win feels good

Coins and XP, a win counter, an easy "next one", and now and then a happy surprise from the bird.

<img src="screens/06-win-with-surprise.png" alt="Every win feels good" width="320">

## 7. A lucky button and a stack-it combo

The bird leaves something shiny every day. Quick chores in one room can become a boss battle in one tap.

<img src="screens/07-lucky-and-stack.png" alt="A lucky button and a stack-it combo" width="320">

## 8. Tidy blitz, with chores you choose

Pick 5 to 20 minutes and tick the chores you fancy, or let it pick for you. Music from Spotify is optional.

<img src="screens/08-blitz-choose.png" alt="Tidy blitz, with chores you choose" width="320">

## 9. Come back to your blitz any time

Leave the screen and the timer keeps counting. A pill on every screen takes you straight back to it.

<img src="screens/09-blitz-pill-on-today.png" alt="Come back to your blitz any time" width="320">

## 10. Stack chores for a bigger win

Each chore is a stage that clears itself when you finish it. Clear them all for a bigger payout.

<img src="screens/10-boss-battle.png" alt="Stack chores for a bigger win" width="320">

## 11. Spend coins on a cosy cottage

Your next treat is always in view. Decorations have pictures, and new rooms unlock as you level up.

<img src="screens/11-cottage-next-treat.png" alt="Spend coins on a cosy cottage" width="320">

## 12. Real rewards for real coins

Add your own: a sweet treat, a pamper evening, pocket money. You choose the list and what is fair.

<img src="screens/12-rewards-with-purses.png" alt="Real rewards for real coins" width="320">

## 13. Everyone has a purse

Give chores to your kids and they earn coins of their own. Rewards for them come out of their purse.

<img src="screens/13-household-purses.png" alt="Everyone has a purse" width="320">

## 14. Help is one tap away

A short guide, the getting-started checklist and answers to common questions.

<img src="screens/14-help.png" alt="Help is one tap away" width="320">

## Try it yourself

```bash
bin/setup
PORT=4000 VITE_RUBY_PORT=4036 bin/dev      # then open http://localhost:4000
```

Sign up and follow the setup. The *Help* screen (bottom of the menu) has a getting-started checklist and answers to common questions.

## Re-making these screenshots and the video

With the dev server running and Chrome installed:

```bash
bin/rails nest_quest:demo_user                         # prints EMAIL= and PASSWORD=
EMAIL=... PASSWORD=... ruby script/demo/capture.rb      # screenshots -> docs/demo/screens
ruby script/demo/readme.rb                              # this page, from captions.yml
ruby script/demo/record.rb                              # the short video, from the captions marked video: true
```
