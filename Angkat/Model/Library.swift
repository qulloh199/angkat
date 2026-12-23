import Foundation

/// Pustaka bawaan. Format tiap baris: alat|catatan|nama|kata kunci lain.
/// Catatan: w beban, b berat badan, a bantuan, t durasi, c kardio.
/// Jangan mengubah nama yang sudah ada: ID diturunkan dari nama.
enum Library {
    static let all: [Exercise] = parse(source)

    static func slug(_ name: String) -> String {
        let folded = Exercise.fold(name).lowercased()
        return folded.split { !($0.isLetter || $0.isNumber) }.joined(separator: "-")
    }

    static func parse(_ text: String) -> [Exercise] {
        var muscle: Muscle = .chest
        var result: [Exercise] = []
        for line in text.split(separator: "\n") {
            if line.hasPrefix("#") {
                if let next = Muscle(rawValue: String(line.dropFirst())) { muscle = next }
                continue
            }
            let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 4, let gear = gears[parts[0]], let track = tracks[parts[1]] else { continue }
            result.append(Exercise(id: slug(parts[2]), name: parts[2], alias: parts[3], muscle: muscle,
                                   equipment: gear, track: track, isCustom: false))
        }
        return result
    }

    private static let gears: [String: Equipment] = [
        "mc": .machine, "cb": .cable, "pl": .plateLoaded, "sm": .smith, "bb": .barbell, "db": .dumbbell,
        "kb": .kettlebell, "bw": .bodyweight, "bd": .band, "cd": .cardio, "ot": .other,
    ]
    private static let tracks: [String: Track] = [
        "w": .weight, "b": .bodyweight, "a": .assisted, "t": .time, "c": .cardio,
    ]

    static let source = """
#chest
mc|w|Chest Press Machine|mesin dorong dada duduk seated
mc|w|Incline Chest Press Machine|mesin dada atas miring
mc|w|Decline Chest Press Machine|mesin dada bawah
mc|w|Pec Deck|butterfly mesin fly kupu kupu
pl|w|Hammer Strength Chest Press|iso lateral mesin dada
pl|w|Hammer Strength Incline Press|iso lateral dada atas
pl|w|Hammer Strength Decline Press|iso lateral dada bawah
cb|w|Cable Crossover|kabel silang fly dada
cb|w|Low to High Cable Fly|kabel dada atas
cb|w|High to Low Cable Fly|kabel dada bawah
cb|w|Cable Chest Press|dorong dada kabel berdiri
cb|w|Single Arm Cable Fly|fly satu tangan
sm|w|Smith Machine Bench Press|dada datar
sm|w|Smith Machine Incline Press|dada atas
sm|w|Smith Machine Decline Press|dada bawah
bb|w|Barbell Bench Press|flat dada bangku datar
bb|w|Incline Barbell Bench Press|dada atas miring
bb|w|Decline Barbell Bench Press|dada bawah
bb|w|Paused Bench Press|bench jeda
bb|w|Floor Press|dada di lantai
db|w|Dumbbell Bench Press|flat dada datar
db|w|Incline Dumbbell Press|dada atas miring
db|w|Decline Dumbbell Press|dada bawah
db|w|Dumbbell Fly|flat kupu kupu
db|w|Incline Dumbbell Fly|fly dada atas
db|w|Dumbbell Pullover|dada punggung
db|w|Dumbbell Squeeze Press|hex press
ot|w|Svend Press|plat jepit dada
ot|w|Landmine Chest Press|landmine dada
bw|b|Push Up|pushup dorong lantai
bw|b|Incline Push Up|push up tangan di atas
bw|b|Decline Push Up|push up kaki di atas
bw|b|Wide Push Up|push up lebar
bw|b|Chest Dip|dips dada paralel
mc|a|Assisted Chest Dip|dips bantuan mesin
bd|w|Band Chest Press|karet dada
#back
mc|w|Lat Pulldown|tarik ke bawah sayap
mc|w|Wide Grip Lat Pulldown|pulldown lebar
mc|w|Close Grip Lat Pulldown|pulldown sempit
mc|w|Reverse Grip Lat Pulldown|pulldown underhand supinasi
mc|w|Neutral Grip Lat Pulldown|pulldown netral v bar
mc|w|Single Arm Lat Pulldown|pulldown satu tangan
mc|w|Seated Row Machine|mesin dayung punggung
mc|w|High Row Machine|mesin row atas
mc|w|Pullover Machine|mesin pullover lat
mc|w|Back Extension Machine|mesin punggung bawah lower back
pl|w|Hammer Strength High Row|iso lateral row
pl|w|Hammer Strength Low Row|iso lateral row bawah
pl|w|Hammer Strength Lat Pulldown|iso lateral pulldown
pl|w|T-Bar Row|t bar dayung
pl|w|Chest Supported T-Bar Row|t bar tumpuan dada
cb|w|Seated Cable Row|low row dayung kabel duduk
cb|w|Wide Grip Seated Cable Row|dayung kabel lebar
cb|w|Single Arm Cable Row|dayung satu tangan
cb|w|Straight Arm Pulldown|pulldown lengan lurus pullover kabel
cb|w|Kneeling Cable Pulldown|pulldown berlutut
sm|w|Smith Machine Row|dayung smith
bb|w|Conventional Deadlift|deadlift angkat dari lantai
bb|w|Rack Pull|deadlift setengah
bb|w|Deficit Deadlift|deadlift berpijak tinggi
ot|w|Trap Bar Deadlift|hex bar deadlift
bb|w|Barbell Row|bent over row dayung
bb|w|Pendlay Row|row dari lantai
bb|w|Underhand Barbell Row|yates row
bb|w|Seal Row|row tengkurap
db|w|Single Arm Dumbbell Row|dayung satu tangan
db|w|Bent Over Dumbbell Row|dayung dua tangan
db|w|Chest Supported Dumbbell Row|incline row
db|w|Renegade Row|row posisi plank
db|w|Kroc Row|row berat
ot|w|Meadows Row|landmine row
bw|b|Pull Up|tarik palang overhand
bw|b|Chin Up|tarik palang underhand
bw|b|Neutral Grip Pull Up|pull up netral
bw|b|Wide Grip Pull Up|pull up lebar
mc|a|Assisted Pull Up|pull up bantuan mesin gravitron
mc|a|Assisted Chin Up|chin up bantuan mesin
bw|b|Inverted Row|australian pull up
bw|b|Back Extension|hyperextension roman chair punggung bawah
bw|b|Superman|tengkurap punggung bawah
bw|t|Dead Hang|gantung palang
bd|w|Band Pulldown|karet punggung
bd|w|Band Row|karet dayung
#shoulders
mc|w|Shoulder Press Machine|mesin dorong bahu
mc|w|Lateral Raise Machine|mesin bahu samping
mc|w|Rear Delt Machine|reverse pec deck fly bahu belakang
pl|w|Hammer Strength Shoulder Press|iso lateral bahu
pl|w|Viking Press|press bahu berdiri
sm|w|Smith Machine Shoulder Press|bahu smith
sm|w|Smith Machine Shrug|trapezius
cb|w|Cable Lateral Raise|bahu samping kabel
cb|w|Cable Front Raise|bahu depan kabel
cb|w|Cable Rear Delt Fly|bahu belakang kabel
cb|w|Face Pull|tali bahu belakang
cb|w|Cable Upright Row|kabel tarik tegak
cb|w|Cable External Rotation|rotator cuff
cb|w|Cable Internal Rotation|rotator cuff
cb|w|Cable Shrug|trapezius kabel
bb|w|Overhead Press|military press ohp berdiri
bb|w|Seated Barbell Shoulder Press|bahu duduk
bb|w|Push Press|dorong bantuan kaki
bb|w|Barbell Upright Row|tarik tegak
bb|w|Barbell Shrug|trapezius
bb|w|Barbell Front Raise|bahu depan
db|w|Dumbbell Shoulder Press|bahu duduk
db|w|Standing Dumbbell Press|bahu berdiri
db|w|Arnold Press|bahu putar
db|w|Dumbbell Lateral Raise|bahu samping
db|w|Leaning Lateral Raise|bahu samping miring
db|w|Dumbbell Front Raise|bahu depan
db|w|Dumbbell Rear Delt Fly|bahu belakang
db|w|Dumbbell Shrug|trapezius
db|w|Dumbbell Upright Row|tarik tegak
ot|w|Plate Front Raise|bahu depan plat
ot|w|Landmine Press|bahu landmine
kb|w|Kettlebell Press|bahu kettlebell
bw|b|Pike Push Up|push up bahu
bw|b|Handstand Push Up|push up terbalik
bd|w|Band Pull Apart|karet bahu belakang
bd|w|Band Lateral Raise|karet bahu samping
#biceps
mc|w|Biceps Curl Machine|mesin bisep
mc|w|Preacher Curl Machine|mesin preacher
cb|w|Cable Curl|bisep kabel
cb|w|Rope Hammer Curl|tali bisep
cb|w|Bayesian Cable Curl|bisep kabel belakang
cb|w|High Cable Curl|bisep kabel atas
cb|w|Single Arm Cable Curl|bisep satu tangan
bb|w|Barbell Curl|bisep barbel
bb|w|EZ Bar Curl|bisep ez
bb|w|EZ Bar Preacher Curl|bisep preacher
bb|w|Reverse Barbell Curl|bisep terbalik
bb|w|Drag Curl|bisep tarik
db|w|Dumbbell Curl|bisep
db|w|Alternating Dumbbell Curl|bisep bergantian
db|w|Hammer Curl|bisep palu
db|w|Incline Dumbbell Curl|bisep miring
db|w|Concentration Curl|bisep duduk
db|w|Dumbbell Preacher Curl|bisep preacher
db|w|Spider Curl|bisep tengkurap
db|w|Zottman Curl|bisep lengan bawah
db|w|Cross Body Hammer Curl|bisep silang
bd|w|Band Curl|karet bisep
#triceps
mc|w|Triceps Extension Machine|mesin trisep
mc|w|Triceps Press Machine|seated dip mesin
mc|a|Assisted Triceps Dip|dips bantuan mesin
cb|w|Triceps Pushdown|pressdown trisep kabel
cb|w|Rope Pushdown|tali trisep
cb|w|Reverse Grip Pushdown|trisep terbalik
cb|w|Single Arm Pushdown|trisep satu tangan
cb|w|Overhead Cable Extension|trisep atas kepala
cb|w|Cable Kickback|trisep belakang
sm|w|Smith Machine Close Grip Press|trisep smith
bb|w|Close Grip Bench Press|trisep bench sempit
bb|w|Skull Crusher|lying triceps extension ez
bb|w|JM Press|trisep barbel
db|w|Overhead Dumbbell Extension|trisep atas kepala
db|w|Single Arm Overhead Extension|trisep satu tangan
db|w|Dumbbell Kickback|trisep belakang
db|w|Lying Dumbbell Triceps Extension|trisep berbaring
db|w|Tate Press|trisep dumbbell
bw|b|Triceps Dip|dips trisep paralel
bw|b|Bench Dip|dips bangku
bw|b|Diamond Push Up|push up sempit
bd|w|Band Pushdown|karet trisep
#forearms
bb|w|Wrist Curl|pergelangan tangan
bb|w|Reverse Wrist Curl|pergelangan terbalik
db|w|Dumbbell Wrist Curl|pergelangan tangan
cb|w|Cable Wrist Curl|pergelangan kabel
ot|w|Hand Gripper|genggaman grip
ot|w|Wrist Roller|gulung pergelangan
ot|t|Plate Pinch Hold|jepit plat
#quads
mc|w|Leg Extension|mesin paha depan lurus kaki
mc|w|Seated Leg Press|leg press duduk pin
mc|w|Single Leg Extension|paha depan satu kaki
pl|w|Leg Press 45|leg press miring dorong kaki
pl|w|Single Leg Press|leg press satu kaki
pl|w|Hack Squat Machine|mesin hack squat
pl|w|Pendulum Squat|mesin squat ayun
pl|w|V-Squat Machine|mesin v squat
pl|w|Belt Squat Machine|mesin squat sabuk
sm|w|Smith Machine Squat|jongkok smith
sm|w|Smith Machine Front Squat|squat depan smith
sm|w|Smith Machine Lunge|lunge smith
sm|w|Smith Machine Split Squat|bulgarian smith
bb|w|Barbell Back Squat|squat jongkok
bb|w|Front Squat|squat depan
bb|w|Pause Squat|squat jeda
bb|w|Box Squat|squat kotak
bb|w|Zercher Squat|squat siku
bb|w|Barbell Lunge|lunge barbel
db|w|Goblet Squat|squat dumbbell
db|w|Dumbbell Squat|jongkok dumbbell
db|w|Dumbbell Lunge|lunge langkah
db|w|Walking Lunge|lunge jalan
db|w|Reverse Lunge|lunge mundur
db|w|Bulgarian Split Squat|squat satu kaki
db|w|Dumbbell Step Up|naik bangku
kb|w|Kettlebell Goblet Squat|squat kettlebell
ot|w|Landmine Squat|squat landmine
bw|b|Air Squat|squat tanpa beban bodyweight
bw|b|Pistol Squat|squat satu kaki
bw|b|Jump Squat|squat lompat
bw|b|Bodyweight Lunge|lunge tanpa beban
bw|b|Sissy Squat|paha depan
bw|t|Wall Sit|duduk dinding
#hamstrings
mc|w|Lying Leg Curl|mesin paha belakang tengkurap
mc|w|Seated Leg Curl|mesin paha belakang duduk
mc|w|Standing Leg Curl|mesin paha belakang berdiri
cb|w|Cable Pull Through|tarik kabel di antara kaki
cb|w|Cable Leg Curl|paha belakang kabel
sm|w|Smith Machine Romanian Deadlift|rdl smith
bb|w|Romanian Deadlift|rdl paha belakang
bb|w|Stiff Leg Deadlift|deadlift kaki lurus
bb|w|Good Morning|bungkuk barbel
db|w|Dumbbell Romanian Deadlift|rdl dumbbell
db|w|Single Leg Romanian Deadlift|rdl satu kaki
db|w|Dumbbell Leg Curl|paha belakang dumbbell
bw|b|Nordic Hamstring Curl|nordic
bw|b|Glute Ham Raise|ghr
ot|b|Stability Ball Leg Curl|gym ball paha belakang
#glutes
mc|w|Glute Kickback Machine|mesin bokong tendang belakang
mc|w|Hip Thrust Machine|mesin bokong
mc|w|Multi Hip Machine|mesin pinggul
pl|w|Plate Loaded Hip Thrust|glute drive booty builder
cb|w|Cable Glute Kickback|tendang belakang kabel
sm|w|Smith Machine Hip Thrust|bokong smith
bb|w|Barbell Hip Thrust|bokong barbel
bb|w|Barbell Glute Bridge|jembatan bokong
bb|w|Sumo Deadlift|deadlift lebar
db|w|Dumbbell Hip Thrust|bokong dumbbell
db|w|Dumbbell Sumo Squat|squat lebar plie
kb|w|Kettlebell Swing|ayun kettlebell
kb|w|Kettlebell Deadlift|deadlift kettlebell
bw|b|Glute Bridge|jembatan bokong
bw|b|Single Leg Glute Bridge|jembatan satu kaki
bw|b|Donkey Kick|tendang belakang merangkak
bw|b|Frog Pump|bokong
#hips
mc|w|Hip Adduction Machine|mesin paha dalam adductor tutup
mc|w|Hip Abduction Machine|mesin paha luar abductor buka
cb|w|Cable Hip Abduction|paha luar kabel
cb|w|Cable Hip Adduction|paha dalam kabel
bd|b|Banded Lateral Walk|jalan samping karet
bd|b|Banded Clamshell|buka paha karet
bw|b|Side Lying Leg Raise|angkat kaki samping
bw|t|Copenhagen Plank|plank paha dalam
#calves
mc|w|Standing Calf Raise Machine|mesin betis berdiri
mc|w|Seated Calf Raise Machine|mesin betis duduk
mc|w|Rotary Calf Machine|mesin betis putar
pl|w|Leg Press Calf Raise|betis leg press
pl|w|Plate Loaded Seated Calf Raise|betis duduk plat
sm|w|Smith Machine Calf Raise|betis smith
bb|w|Barbell Calf Raise|betis barbel
db|w|Dumbbell Calf Raise|betis dumbbell
bw|b|Bodyweight Calf Raise|betis jinjit
bw|b|Donkey Calf Raise|betis bungkuk
bw|b|Tibialis Raise|tulang kering
#core
mc|w|Abdominal Crunch Machine|mesin perut
mc|w|Torso Rotation Machine|mesin putar pinggang oblique
cb|w|Cable Crunch|perut kabel berlutut
cb|w|Cable Woodchopper|putar kabel oblique
cb|w|Pallof Press|anti rotasi kabel
cb|w|Cable Side Bend|pinggang samping kabel
db|w|Dumbbell Side Bend|pinggang samping
ot|w|Russian Twist|putar perut
ot|w|Medicine Ball Slam|banting bola
ot|b|Ab Wheel Rollout|roda perut
ot|b|Stability Ball Crunch|gym ball perut
bw|b|Crunch|perut
bw|b|Sit Up|perut
bw|b|Decline Sit Up|perut bangku miring
bw|b|Bicycle Crunch|perut sepeda
bw|b|Reverse Crunch|perut bawah
bw|b|Lying Leg Raise|angkat kaki perut bawah
bw|b|Hanging Leg Raise|gantung angkat kaki
bw|b|Hanging Knee Raise|gantung angkat lutut
bw|b|Captain's Chair Leg Raise|angkat kaki kursi
bw|b|V-Up|perut
bw|b|Toe Touch|perut sentuh kaki
bw|b|Dead Bug|inti
bw|b|Bird Dog|inti
bw|b|Dragon Flag|perut
bw|t|Plank|papan inti
bw|t|Side Plank|plank samping
bw|t|Hollow Hold|tahan inti
bw|t|L-Sit|tahan kaki lurus
bw|t|Flutter Kicks|kaki kayuh
bw|t|Mountain Climber|lari plank
#fullBody
bb|w|Power Clean|angkat olimpik
bb|w|Hang Clean|angkat olimpik
bb|w|Clean and Jerk|angkat olimpik
bb|w|Snatch|angkat olimpik
bb|w|Barbell Thruster|squat press
db|w|Dumbbell Thruster|squat press
db|w|Dumbbell Snatch|angkat satu tangan
db|w|Farmer's Walk|jalan bawa beban carry
kb|w|Kettlebell Clean and Press|kettlebell
kb|w|Kettlebell Snatch|kettlebell
kb|w|Turkish Get Up|bangun kettlebell
ot|w|Sled Push|dorong kereta
ot|w|Sled Pull|tarik kereta
ot|w|Wall Ball|lempar bola dinding
ot|w|Sandbag Carry|bawa karung pasir
ot|w|Tire Flip|balik ban
ot|t|Battle Rope|tali tempur
ot|b|TRX Row|suspension dayung
ot|b|TRX Push Up|suspension dada
bw|b|Burpee|lompat push up
bw|b|Box Jump|lompat kotak
bw|t|Bear Crawl|merangkak
bw|t|Jumping Jack|lompat bintang
#cardio
cd|c|Treadmill|lari jalan
cd|c|Incline Treadmill Walk|jalan menanjak 12 3 30
cd|c|Elliptical|cross trainer
cd|c|Stationary Bike|sepeda statis upright
cd|c|Recumbent Bike|sepeda sandar
cd|c|Spin Bike|sepeda spinning
cd|c|Air Bike|assault bike
cd|c|Rowing Machine|dayung rower
cd|c|Stair Climber|tangga stairmaster
cd|c|Ski Erg|ski
cd|c|Arc Trainer|kardio
cd|c|Jacob's Ladder|tangga panjat
cd|c|Arm Ergometer|kayuh tangan
bw|c|Outdoor Run|lari luar
bw|c|Outdoor Walk|jalan kaki
bw|c|Outdoor Cycling|sepeda luar
bw|c|Swimming|renang
ot|c|Jump Rope|lompat tali skipping
"""
}
