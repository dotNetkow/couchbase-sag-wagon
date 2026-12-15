"""Source of truth for the 40 repair guides (Appendix A).

Original text written for SAG Wagon. Run `python3 tools/guides/build_guides.py`
to regenerate SagWagon/Resources/guides.json.

Phrases describe each problem the way riders talk about it. They were written
without looking at the Appendix B test queries' wording on purpose
(section 12): do not copy test queries in here.
"""

MAKE_SAFE = "Stop well off the road. Do not ride this bike."
SAG = "Tap Request SAG. Wait somewhere visible and safe for the driver."

G = []

def g(slug, title, summary, rideability, minutes, tools, steps, phrases, parts=()):
    G.append(dict(slug=slug, title=title, summary=summary, rideability=rideability, minutes=minutes,
                  tools=list(tools), steps=list(steps), phrases=list(phrases), requiredParts=list(parts)))

# ---------------- Tires and wheels ----------------
g("flat-tube-replace", "Replace a flat inner tube",
  "The tire has lost air and the wheel has an inner tube.", "ride_on", 15,
  ["tire levers", "mini pump or CO2"],
  ["Shift to the smallest rear cog, open the brake if it has a quick release, and take the wheel off.",
   "Let out any air left. Push the tire bead into the rim's center channel all the way around.",
   "Hook one lever under the bead opposite the valve, then a second lever a hand's width away. Slide it around.",
   "Pull the old tube out. Run your fingers carefully around the inside of the tire to find anything sharp.",
   "Put a little air in the new tube so it holds its shape. Put the valve in first, then tuck the tube in.",
   "Roll the bead back on with your thumbs, finishing at the valve. Check no tube is pinched under the bead.",
   "Inflate to riding pressure. Refit the wheel, close the brake, and spin it to check."],
  ["my tire is flat", "tire lost all its air", "riding on the rim", "slow leak in the rear tire",
   "tire feels squishy and low", "need to change a tube", "rear wheel is going flat", "front tire is deflated"], parts=["spare tube"])

g("flat-tubeless-plug", "Plug a tubeless tire",
  "A tubeless tire has a hole that sealant can't close.", "ride_on", 10,
  ["tubeless plug kit", "mini pump or CO2"],
  ["Spin the wheel with the hole at the bottom for a few seconds so sealant reaches it.",
   "If air or sealant is still escaping, find the hole. Pull out any thorn, glass or wire.",
   "Load a plug strip into the insertion tool.",
   "Push the tool straight into the hole until about a third of the plug is left outside.",
   "Pull the tool straight out. The plug stays in the tire.",
   "Inflate. If it still leaks, add a second plug next to the first.",
   "Trim the plug ends only if they are very long. Check pressure again after a few miles."],
  ["sealant is leaking from the tread", "tubeless tire losing air", "tubeless puncture won't seal",
   "hissing from my tubeless tire", "need to plug a hole in the tire", "liquid sealant squirting out of the tire", "tubeless tire spitting milky fluid"], parts=["tubeless plug"])

g("tire-sidewall-cut", "Boot a cut tire",
  "The tire casing is cut, so a new tube would push out through the gap.", "ride_easy", 15,
  ["tire boot or folded cash or energy bar wrapper", "tire levers", "mini pump or CO2"],
  ["Let all the air out and take the tire off one side of the rim.",
   "Find the cut from the inside. If the tube is poking through it, that is the problem.",
   "Lay a tire boot over the cut on the inside of the casing. Folded paper money or a gel wrapper works.",
   "Hold the boot in place, put the tube back in, and refit the bead.",
   "Inflate slowly to a little below normal pressure. Watch the cut. Nothing should bulge.",
   "Ride easy to the next stop and replace the tire. Request SAG if it bulges again."],
  ["gash in the side of the tire", "tube sticking out through the tire", "tire casing is torn",
   "big cut in my tire", "tire has a hernia", "the tire has a tear and the tube shows", "bubble on the tire sidewall"], parts=["tire boot"])

g("valve-wont-inflate", "Valve won't take air",
  "The pump won't push air in, or air rushes back out at the valve.", "ride_on", 5,
  ["mini pump or CO2"],
  ["For a Presta valve, unscrew the small nut on top all the way. Press it once to free it.",
   "Push the pump head straight on, far enough to cover the threads. Lock the lever.",
   "Pump with the valve held straight. A bent valve stem lets air leak past the head.",
   "If air hisses from the valve core, tighten the core with the valve tool or fingers.",
   "If the valve stem is torn from the tube, replace the tube.",
   "Take the pump head straight off, then screw the little nut closed."],
  ["pump won't put air in", "air hisses out at the valve", "valve stuck closed",
   "presta valve is not working", "pump head keeps popping off", "can't get any air into the tube", "valve core is loose"])

g("repeat-flat-find-cause", "Find what keeps flatting you",
  "You've had more than one flat and need to find the cause before the next tube.", "ride_on", 15,
  ["tire levers", "mini pump"],
  ["Pump a little air into the dead tube and listen for the hiss to find the hole.",
   "Line the tube up with the tire, valve at the valve hole. The hole in the tube points to the trouble spot.",
   "If the hole is on the outside, search the tire there. Look for a tiny wire or glass shard.",
   "If the hole is on the rim side, check the rim tape. An exposed spoke hole will keep cutting tubes.",
   "Cover exposed spoke holes with tape or a boot.",
   "Remove the cause, then fit the new tube and inflate to full pressure."],
  ["flatted again right after fixing it", "keep getting flats", "another puncture on the same wheel",
   "tubes keep going flat", "something in my tire keeps puncturing it", "flatted again for the second time today", "every new tube goes flat"], parts=["spare tube"])

g("pinch-flat", "Fix a pinch flat",
  "Hitting an edge squeezed the tube against the rim and cut two slits.", "ride_on", 15,
  ["tire levers", "mini pump or CO2"],
  ["Take the wheel out and check the rim edge for dents or cracks. Request SAG if the rim is cracked.",
   "Remove the tube. Pinch cuts come in a pair, like a snakebite.",
   "Check the tire sidewall for a cut at the same spot.",
   "Fit a new tube carefully so it is not twisted.",
   "Inflate to full pressure. Low pressure is the usual cause of a pinch flat.",
   "Ride around the next sharp edge rather than over it."],
  ["snakebite puncture", "flat after hitting a rock hard", "two slits in the tube",
   "bottomed out on a bump and lost air", "rim smacked the edge of the road", "two small cuts in the tube after a hard hit", "flat right after slamming into an edge"], parts=["spare tube"])

g("co2-inflator-use", "Use a CO2 inflator",
  "How to fill a tire with a CO2 cartridge without wasting it.", "ride_on", 3,
  ["CO2 inflator head", "CO2 cartridge", "glove or wrapper"],
  ["Make sure the tire bead is seated and the valve is open.",
   "Screw the cartridge into the head. Some heads pierce it right away, so be ready.",
   "Hold the cartridge with a glove or wrapper. It gets very cold.",
   "Press the head firmly onto the valve and release gas in short bursts.",
   "Check the tire by squeezing it. Stop when it is firm.",
   "CO2 leaks out of tubes within a day. Top up with air at the finish."],
  ["how do I use a co2 cartridge", "co2 canister for the tire", "inflate with a cartridge",
   "my co2 head is confusing", "fill the tire fast", "out of air and only have a co2 cartridge"], parts=["CO2 cartridge"])

g("broken-spoke", "Ride home on a broken spoke",
  "A spoke snapped. The wheel will be weaker and may rub.", "ride_easy", 10,
  ["zip ties or tape", "spoke wrench if you carry one"],
  ["Find the broken spoke. Wrap it around a neighbor spoke or tape it so it can't flap.",
   "Spin the wheel and see whether the rim hits the brake or frame.",
   "If it rubs a rim brake, open the brake's quick release.",
   "If you carry a spoke wrench, loosen the spokes on either side of the gap a half turn to pull the rim straight.",
   "Check that you still have brakes on the other wheel.",
   "Ride easy to the next stop. Request SAG if the rim hits the frame."],
  ["spoke snapped", "loose wire flapping in my wheel", "metal rod broke in the rear wheel",
   "heard a twang from the wheel", "spoke is dangling", "spoke popped and the wheel rubs"])

g("wheel-out-of-true", "Straighten a wobbly wheel",
  "The rim moves left and right as it turns and may rub the brake.", "ride_easy", 10,
  ["spoke wrench if you carry one"],
  ["Lift the wheel and spin it. Use the brake pad as a guide to see where the rim moves.",
   "Squeeze pairs of spokes to find one that is very loose. A loose spoke is usually the cause.",
   "With a spoke wrench, tighten that spoke a quarter turn at a time. Check after each turn.",
   "Without a spoke wrench, open a rim brake so it doesn't rub.",
   "Don't chase perfection. You only need it to clear the brake and frame.",
   "Ride easy to the next stop. Request SAG if the rim hits the frame."],
  ["rim moves left and right", "wheel is bent", "rim rubs the brake pad on one spot",
   "wheel is not straight anymore", "taco'd wheel", "rim wobbling as it spins", "wheel has a wiggle in it"])

g("loose-wheel-axle", "Wheel is loose in the frame",
  "The wheel shifts in the dropouts. It could come out.", "do_not_ride", 5,
  ["multi-tool"],
  [MAKE_SAFE,
   "Check the quick release lever or thru-axle. If it is open or missing, that is the cause.",
   "Seat the wheel fully in the dropouts with the bike's weight on it.",
   "Close the lever firmly or tighten the thru-axle by hand.",
   "If the axle, dropout or lever is damaged, or the wheel still moves, keep it off the road.",
   SAG],
  ["wheel shifts sideways when I lean", "quick release came open", "thru axle is loose",
   "wheel clunks in the dropouts", "the hub is not tight in the frame", "axle came loose"])

g("tire-bead-not-seated", "Tire won't sit right on the rim",
  "After a fix, the tire bulges or dips in places and the wheel feels lumpy.", "ride_on", 5,
  ["mini pump"],
  ["Let most of the air out.",
   "Push the valve up into the tire so the tube isn't trapped under the bead.",
   "Work around the wheel, squeezing the tire and pushing the bead into the center of the rim.",
   "Inflate slowly to about half pressure. Look for the thin line on the tire sidewall. It should be an even distance from the rim all the way round.",
   "Where the line dips, deflate and massage that spot again.",
   "Inflate to full pressure and spin to check."],
  ["tire is lumpy after changing it", "bead is not sitting in the rim", "tire hops up and down when rolling",
   "tire line is uneven around the rim", "wheel feels like an egg", "tire looks uneven after fixing a flat"])

# ---------------- Chain and drivetrain ----------------
g("chain-drop-inner", "Chain falls off toward the frame",
  "The chain drops past the smallest front chainring onto the frame.", "ride_on", 5,
  ["small screwdriver or multi-tool"],
  ["Stop pedaling at once so the chain doesn't jam between ring and frame.",
   "Shift the front to the small ring.",
   "Lift the chain onto the bottom of the small ring with your fingers.",
   "Lift the rear wheel and turn the pedals forward slowly so the chain climbs on.",
   "If it keeps happening, the inner limit screw on the front derailleur is too loose.",
   "Turn the L screw a quarter turn clockwise and test the shift again."],
  ["chain drops off the small ring", "chain falls to the inside", "chain fell between the ring and the frame",
   "dropped my chain shifting to the little ring", "chain slipped off the inner chainring", "chain derails toward the bottom bracket"])

g("chain-drop-outer", "Chain falls off past the big ring",
  "The chain jumps off the big front chainring on the crank side.", "ride_on", 5,
  ["small screwdriver or multi-tool"],
  ["Stop pedaling.",
   "Hook the chain back onto the top of the big ring with your fingers.",
   "Lift the rear wheel and turn the pedals forward so it settles.",
   "Check the chain isn't twisted or bent.",
   "If it repeats, the outer limit screw on the front derailleur is too loose.",
   "Turn the H screw a quarter turn clockwise and test the shift again."],
  ["chain jumped off the big ring", "chain fell off toward the crank", "chain overshoots the large chainring",
   "chain dropped to the outside", "chain came off over the top", "chain unshipped past the big chainring"])

g("broken-chain", "Fix a broken chain",
  "The chain has snapped or a link has come apart.", "ride_easy", 15,
  ["chain tool", "quick link"],
  ["Get the chain off the bike and find the broken link.",
   "Use the chain tool to push out the damaged link so both ends are narrow inner links.",
   "Route the chain back through the derailleurs.",
   "Join the two ends with a quick link. Pull hard on the pedal with the brake on to snap it shut.",
   "Without a quick link, rejoin with the chain tool, pressing the pin until it sticks out equally on both sides.",
   "Check the link moves freely. A shorter chain may not reach the biggest cogs, so avoid big-big gears.",
   "Ride easy to the next stop."],
  ["chain broke", "chain came apart", "chain link split open", "chain is in two pieces",
   "pedals spin freely and the chain is on the ground", "chain link broke while climbing"], parts=["quick link"])

g("chain-skipping", "Chain skips under load",
  "Pedaling hard makes the chain jump or slip on the cogs.", "ride_easy", 10,
  ["multi-tool"],
  ["Check for a stiff link. Pedal backward slowly and watch the chain pass the rear derailleur.",
   "If a link kinks, flex it side to side with your fingers until it moves freely.",
   "Try a small quarter turn of the barrel adjuster on the rear derailleur.",
   "If it only skips on worn favorite cogs, use other gears.",
   "Ride easy and stay seated on climbs. Standing hard can make it slip suddenly.",
   "Have a mechanic check chain and cog wear at the next stop."],
  ["chain slips when I stand up", "chain jumps on the cassette", "slipping under hard pedaling",
   "pedal drops suddenly when I push", "drivetrain slips on climbs", "chain jumps when I put power down"])

g("rear-shifting-misaligned", "Rear gears shift badly",
  "The rear derailleur hesitates, makes noise, or shifts on its own.", "ride_on", 5,
  ["none, uses the barrel adjuster"],
  ["Shift to a middle cog and pedal. Listen for ticking.",
   "If it is slow shifting to bigger cogs, turn the barrel adjuster on the derailleur or shifter counterclockwise a half turn.",
   "If it is slow shifting to smaller cogs, turn it clockwise a half turn.",
   "Shift through all gears. Adjust in quarter turns until it is quiet.",
   "Check the derailleur cable isn't caught on anything."],
  ["rear derailleur needs adjusting", "ticking noise in the back gears", "gears change by themselves",
   "shifting is slow in the rear", "chain won't settle on a cog", "back derailleur is out of adjustment"])

g("bent-derailleur-hanger", "Bent derailleur hanger",
  "A knock bent the part that holds the rear derailleur. Shifting is off and it may hit the spokes.", "ride_easy", 10,
  ["none"],
  ["Look at the rear derailleur from behind. The cogs and the derailleur pulleys should be in a straight vertical line.",
   "If it tilts toward the wheel, don't shift into the biggest cogs. It could catch the spokes.",
   "If you know how, gently bend it back by hand with the wheel in. Take your time.",
   "Use the barrel adjuster to tune it a little.",
   "Stay in the middle and smaller gears.",
   "Ride easy to the next stop. Request SAG if it touches the spokes."],
  ["derailleur got knocked and bent", "dropped the bike on the drive side", "derailleur is crooked",
   "hanger is bent", "derailleur hangs at an angle toward the wheel", "crashed and now the gears are off", "laid the bike down and shifting went wrong", "derailleur got hit and now it skips gears"])

g("derailleur-in-spokes", "Derailleur caught in the spokes",
  "The rear derailleur went into the wheel. Often it breaks the hanger or spokes.", "do_not_ride", 10,
  ["multi-tool"],
  [MAKE_SAFE,
   "Do not force the pedals. Undo the quick release or thru-axle and ease the wheel out.",
   "Pull the derailleur out of the spokes gently.",
   "Check for broken spokes, a snapped hanger and a twisted chain.",
   "If you can, zip tie the derailleur and chain out of the way so the wheel rolls freely.",
   SAG],
  ["derailleur went into the wheel", "rear mech is tangled in the spokes", "loud crunch and the back wheel locked",
   "derailleur ripped off", "rear wheel stopped and the mech is mangled", "rear derailleur got pulled into the wheel"])

g("front-derailleur-rub", "Front derailleur rubs the chain",
  "The chain scrapes the front derailleur cage.", "ride_on", 5,
  ["none, uses trim or barrel adjuster"],
  ["Note which front ring and rear cog you're in when it rubs.",
   "Avoid cross-chaining. Big front ring with biggest rear cogs, or small with smallest, causes rub.",
   "Many shifters have a half click trim position. Nudge the front shifter lightly.",
   "If it rubs everywhere, turn the front barrel adjuster a quarter turn and try again.",
   "Electronic shifting usually trims by itself. Shift to a better gear combination."],
  ["chain scrapes the front derailleur", "rubbing noise from the front mech", "chain touching the cage up front",
   "front shifting buzzes", "chain hits the derailleur when pedaling", "chain grinding against the front mech", "noise from the front derailleur in the big ring"])

g("broken-shift-cable", "Shift cable snapped",
  "A rear or front cable broke, so the derailleur is stuck in one gear.", "ride_easy", 10,
  ["multi-tool"],
  ["With a rear break, the chain falls to the smallest cog, which is a very hard gear.",
   "Lift the rear wheel. Turn the high limit screw on the rear derailleur clockwise to push the chain to a middle cog.",
   "Turn the pedals as you go, so the chain moves over.",
   "With a front break, the chain falls to the small ring, which is easy. Leave it.",
   "Tuck the loose cable end away from the spokes.",
   "Ride easy to the next stop."],
  ["shift cable broke", "lever has no tension", "stuck in my hardest gear",
   "derailleur won't move when I click", "cable inside the shifter snapped", "shift lever has gone slack", "shifter clicks but the gears don't change"])

g("electronic-shifting-dead", "Electronic shifting stopped",
  "Electronic gears don't respond.", "ride_easy", 5,
  ["none"],
  ["Check the derailleur battery or the main battery. Many have a light that flashes when you press a button.",
   "Wake the system by spinning the cranks and pressing a shift button.",
   "Check the shifter coin battery if your system uses one.",
   "Unplug and replug any wire you can reach, then retry.",
   "If the battery is dead, choose a middle gear if possible and ride easy.",
   "Charge or swap the battery at the next stop."],
  ["electronic gears dead", "di2 not responding", "wireless shifters don't work", "derailleur battery is flat",
   "clicking the shifter does nothing on my electric groupset", "pressing the shift button doesn't move the derailleur"])

g("dry-squeaky-chain", "Squeaky dry chain",
  "The chain chirps and squeaks because it's dry.", "ride_on", 5,
  ["chain lube if you carry it", "rag"],
  ["Wipe the chain with a rag or glove to remove grit.",
   "Pedal backward and put one drop of lube on each roller.",
   "Spin the cranks for a few turns.",
   "Wipe off extra lube so it doesn't collect dirt.",
   "No lube? Ask at the next stop. A dry chain is noisy but rideable."],
  ["chain is squeaking", "chirping noise every pedal stroke", "drivetrain sounds dry",
   "chain needs oil", "squeal from the chain after the rain", "chain is chirping and squealing"])

g("jammed-chain", "Chain jammed between parts",
  "The chain is wedged between the ring and the frame, or between cogs.", "ride_on", 10,
  ["multi-tool"],
  ["Stop pedaling. Pushing harder makes it worse.",
   "Shift so the derailleurs are in a relaxed position.",
   "Pull the rear derailleur cage forward to slacken the chain.",
   "Work the chain out the way it went in, gently rocking the cranks backward.",
   "Check for twisted or bent links before riding.",
   "Lift the wheel and run through the gears to check."],
  ["chain is stuck and won't turn", "chain wedged in the frame", "cranks locked and the chain is caught",
   "chain got sucked in", "chain trapped between the crank and frame", "chain is wedged and the cranks won't move"])

g("loose-crank-arm", "Loose crank arm",
  "A crank wobbles or clicks. It could come off.", "do_not_ride", 5,
  ["multi-tool"],
  [MAKE_SAFE,
   "Rock the crank arm side to side. A clunk at each pedal stroke means it's loose.",
   "If the arm has pinch bolts, tighten them evenly in turns. Only do this if you carry the right size tool.",
   "If the crank arm has already moved on the spindle, or you can't tighten it, don't ride.",
   SAG],
  ["crank arm wobbles", "left crank is coming off", "crank bolt is loose",
   "the pedal arm moves on the axle", "crank shifted on the spindle", "crank arm clunks every pedal stroke"])

g("clicking-bottom-bracket", "Clicking from the bottom bracket",
  "A click or creak each pedal stroke from the bottom of the frame.", "ride_easy", 5,
  ["multi-tool"],
  ["Check where it comes from. Pedal standing, then seated, then coast.",
   "Check the pedals are tight and the cleats are tight.",
   "Check chainring bolts with the multi-tool.",
   "Check the saddle rails and seat post. Clicks travel through the frame.",
   "If the cranks have play side to side, it's the bottom bracket. Ride easy and have it checked.",
   "Request SAG if the cranks feel loose."],
  ["creaking every pedal stroke", "clicking near the cranks", "noise from the bottom bracket",
   "tick sound when I push the pedals", "creak under the frame when I stand", "clicking from the cranks when climbing"])

# ---------------- Brakes ----------------
g("rim-brake-rub", "Rim brake rubs the wheel",
  "A rim brake pad drags on the rim.", "ride_on", 5,
  ["multi-tool"],
  ["Spin the wheel and look at which pad touches.",
   "Check the brake quick release is closed and the wheel is centered in the frame.",
   "Loosen the brake mounting bolt, squeeze the lever, and tighten while holding it.",
   "Use the centering screw on the side of the caliper to move it away from the rubbing pad.",
   "If the rim is wobbly, see the guide for wobbly wheels."],
  ["brake pad drags on the rim", "wheel won't spin freely, caliper brake", "rim brake is uncentered",
   "one brake pad touches the rim", "the caliper is too close to the rim", "rhythmic rubbing noise from the rim"])

g("disc-brake-rub", "Disc brake rubs",
  "A disc brake rotor touches a pad as the wheel turns.", "ride_on", 5,
  ["multi-tool"],
  ["Check the wheel is fully seated and the axle is tight. This fixes most disc rub.",
   "Look through the caliper at the gap on each side of the rotor.",
   "Loosen the two caliper mounting bolts slightly. Squeeze the brake lever and hold it.",
   "Tighten the bolts while holding the lever, a little at a time on each.",
   "If the rotor is bent, gently straighten it with your fingers. Don't touch braking surfaces with oily hands."],
  ["disc rotor rubbing", "tinging noise from the disc brake", "rotor touches the pad",
   "brake disc is dragging", "swish swish noise from the brakes", "brake is touching and makes a whooshing noise each turn", "rhythmic rubbing from the disc"])

g("brake-lever-no-resistance", "Brake lever pulls to the bar",
  "The brake lever has little or no resistance. The brake won't stop you.", "do_not_ride", 5,
  ["multi-tool"],
  [MAKE_SAFE,
   "For a rim brake, check the quick release is closed and the cable is attached.",
   "For a hydraulic brake, look for fluid on the caliper or hose. A leak can't be fixed on the road.",
   "Pumping a hydraulic lever a few times can bring it back, but do not trust it.",
   "Walk the bike. Use the other brake only to move it to safety.",
   SAG],
  ["brake lever is spongy", "brakes stopped working", "lever squeezes all the way in",
   "can't stop the bike", "no braking power", "brake lever is soft and does nothing"])

g("brake-cable-snapped", "Brake cable snapped",
  "A brake cable broke, so that brake doesn't work at all.", "do_not_ride", 5,
  ["none"],
  [MAKE_SAFE,
   "Coil or tape the loose cable so it can't catch in a wheel.",
   "You still have one brake. Use it only to walk or roll the bike to safety.",
   "Do not ride with one brake on an organized ride.",
   SAG],
  ["brake wire broke", "brake cable came loose", "brake does nothing and the cable is hanging",
   "rear brake cable frayed and snapped", "lost my front brake cable", "brake cable is broken"])

g("disc-pads-worn", "Disc pads worn out",
  "The disc pads are down to metal. They grind and won't stop the bike.", "do_not_ride", 5,
  ["none"],
  [MAKE_SAFE,
   "Look into the caliper. If the pad material is thinner than a coin, it's worn out.",
   "Metal on metal destroys the rotor and doesn't stop the bike.",
   "If you carry spare pads and know how to fit them, you can swap them. Ask the SAG team to check it.",
   SAG],
  ["brakes grinding metal on metal", "disc pads are gone", "brake pads worn through",
   "harsh scraping when braking", "brakes barely slow me down and grind", "brake pads are worn out"])

g("squealing-brakes", "Squealing brakes",
  "The brakes howl or squeal but still stop the bike.", "ride_on", 5,
  ["water bottle", "rag"],
  ["Check that the brakes still stop you firmly. If not, see the guide for a lever with no resistance.",
   "For rim brakes, wipe the rim braking surface with a wet rag to clear grit.",
   "For disc brakes, don't spray anything on the rotor. Squeal after rain usually clears.",
   "Do a few firm stops from moderate speed to bed in the pads.",
   "Have a mechanic look at the next stop if it continues."],
  ["brakes squeal loudly", "howling sound when I brake", "squeaking brakes after the rain",
   "screech from the brakes", "brakes are noisy but working", "brakes scream when I slow down"])

# ---------------- Cockpit and contact points ----------------
g("loose-headset", "Loose headset",
  "The fork knocks in the frame when braking or on bumps.", "do_not_ride", 10,
  ["multi-tool"],
  [MAKE_SAFE,
   "Squeeze the front brake and rock the bike forward and back. A knock at the front means the headset is loose.",
   "Loosen the stem's side bolts a little.",
   "Tighten the top cap bolt a quarter turn until the knock stops but the bars still turn freely.",
   "Line up the stem with the wheel and tighten the side bolts evenly and firmly.",
   "If the knock doesn't go away, or the steering feels wrong, don't ride.",
   SAG],
  ["fork knocks in the frame", "steering has play", "headset rattles", "front feels loose when braking",
   "handlebars wiggle back and forth", "knocking from the fork when braking", "clunking in the head tube"])

g("handlebar-slipping", "Handlebar slipping",
  "The bars rotate in the stem or the stem turns on the fork.", "do_not_ride", 10,
  ["multi-tool"],
  [MAKE_SAFE,
   "Check if the bar rotates in the stem, or if the stem turns away from the wheel.",
   "Line everything up again.",
   "Tighten the stem faceplate bolts in a cross pattern a little at a time.",
   "For a twisted stem, tighten the two side bolts evenly.",
   "Test hard. If anything still moves, it's not safe.",
   SAG],
  ["handlebars rotated down", "bars turned in the stem", "stem twisted on the fork",
   "handlebar moves when I lean on it", "steering is not lined up with the wheel", "bars slip when I push on the hoods"])

g("seatpost-slipping", "Seat post sliding down",
  "The seat post slowly drops into the frame.", "ride_on", 5,
  ["multi-tool"],
  ["Mark the right height with tape, or use the old line of dirt on the post.",
   "Loosen the seat post clamp.",
   "Raise the post to the mark and line up the saddle with the top tube.",
   "Tighten the clamp. Carbon frames need less force than you think. Snug, then a bit more.",
   "Check after a few miles."],
  ["saddle dropped lower", "seatpost slides into the frame", "my saddle height keeps going down",
   "seat post clamp is loose", "saddle is lower than when I started", "saddle slowly slides down while riding"])

g("saddle-loose-or-tilted", "Saddle loose or tilted",
  "The saddle tips or rocks on the seat post.", "ride_on", 5,
  ["multi-tool"],
  ["Find the bolts under the saddle on the seat post head.",
   "Loosen them enough to move the saddle.",
   "Set the top of the saddle level, or tilted slightly down at the front.",
   "Tighten the bolts evenly, swapping between them.",
   "Push down on the front and back of the saddle to check it doesn't move."],
  ["saddle tipped backward", "seat is wobbly", "saddle angle changed",
   "seat rocks when I sit", "saddle clamp bolt came loose", "front of the saddle tilts up"])

g("loose-cleat", "Loose cleat",
  "A shoe cleat has loosened. Your foot moves when clipped in.", "ride_easy", 5,
  ["multi-tool"],
  ["Unclip and look at the cleat. Check for missing bolts.",
   "Line up the cleat with the marks it left on the sole.",
   "Tighten each bolt a little at a time.",
   "If a bolt is missing, tighten the others hard and ride easy.",
   "Clip in and out a few times to check."],
  ["cleat came loose", "cleat bolt fell out", "foot rotates on the pedal",
   "my cleat moved on the shoe sole", "cleat screws are loose", "cleat is twisting on my shoe"])

g("cleat-stuck-in-pedal", "Can't unclip from a pedal",
  "Your shoe won't release from the pedal.", "ride_easy", 5,
  ["multi-tool"],
  ["Lean on something safe or put the other foot down.",
   "Twist your heel straight out firmly. Don't pull up.",
   "If it still won't release, undo the shoe's straps or dial and slide your foot out.",
   "Remove the shoe from the pedal by hand with a hard twist.",
   "Back off the pedal's tension screw to make release easier.",
   "Clean mud or grit out of the cleat and pedal."],
  ["stuck in my clipless pedals", "cleat won't release", "can't unclip", "foot locked in the pedal",
   "pedal won't let go of my shoe", "shoe is locked into the clipless pedal"])

g("loose-pedal", "Loose pedal",
  "A pedal is coming unscrewed from the crank.", "do_not_ride", 5,
  ["multi-tool with pedal hex"],
  [MAKE_SAFE,
   "Check whether the pedal spindle wiggles in the crank arm.",
   "The left pedal has a reverse thread. Tighten it by turning toward the back of the bike.",
   "Tighten the right pedal by turning toward the front of the bike.",
   "If the crank threads are stripped or the pedal body is broken, don't ride.",
   SAG],
  ["pedal is unscrewing", "pedal fell off", "pedal wobbles on the crank",
   "pedal spindle is loose", "pedal threads are stripped", "pedal is coming off the crank"])

g("cracked-frame-or-fork", "Possible crack in frame or fork",
  "A crack, dent or crunch in the frame or fork. It could fail without warning.", "do_not_ride", 5,
  ["none"],
  [MAKE_SAFE,
   "Clean the spot and look closely. A crack is often a fine line that opens when you flex the bike.",
   "Check for creaks, soft spots, or paint that has wrinkled near joints.",
   "Treat any crack, dent or crunch on the fork or near the head tube as failed.",
   "Do not ride it, even slowly.",
   SAG],
  ["crack in the frame", "fork looks damaged", "frame has a split", "carbon frame cracked after the crash",
   "hairline crack near the head tube", "crack in the paint on the frame", "the frame might be cracked", "split near the bottom bracket"])

g("rattling-accessory", "Something is rattling",
  "A loose bottle cage, light, bag or fender makes noise.", "ride_on", 5,
  ["multi-tool", "zip ties or tape"],
  ["Ride slowly over a bump and listen for where it's coming from.",
   "Check bottle cage bolts, light mounts, saddle bag straps and fenders.",
   "Tighten loose bolts. Wrap tape around a loose bottle.",
   "Zip tie anything that's broken, away from the wheels.",
   "Check the quick releases. They should be firm."],
  ["bottle cage is loose", "something is clanking on my bike", "rattle on every bump",
   "light mount is loose", "fender is buzzing", "loose part rattling on the frame"])

SLUGS = [x["slug"] for x in G]
