# 0.6 working notes (branch v06)
Heroes are people, not classes: sv.heroes[0..3] = {name, sex, face, hc, iris, skin, face sliders m{}, lvl, xp, pts, st{str,vit,agi,int,luk}, worn{weapon,shield,outfit,neck,ring[2],ear,brace}, kit[4], gkit[4], pas[2], book{skill: level}}; sv.lead, sv.mates = indexes.
Class (moves of the plain attack) comes from the weapon. Any skill, any outfit for everyone.
Relics: 12 god items. God button (own gauge) = 20 s form: body by weapon, crown by neck, wings by ring, arms by brace, souls by ear.
Meshes: o_{m|f}_{cls}_{tier}, o_{m|f}_{zeus,sea,anubis,odin,storm,necro}, p_{person}.bin (head+hair+neck, sliders as deltas), x_crown_*, x_back_*, x_arms, x_souls, w_*. Built in /home/claude/realm by parts.py -> opt.py -> tools/bake_fig.gd.
Buttons: layout A (LAYS[1]) + god button. Skill previews: assets/clip/<id>.ogv.
Order: art -> figs.gd -> roster/gear -> fight -> main -> pages -> fx -> clips -> tests -> release 0.6 (commit "release ..." on main, versionCode 6).
