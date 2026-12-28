extends RefCounted
## Semua teks cerita. Format baris: [siapa, teks, ekspresi]
## siapa: "leo" atau "mind" (isi kepalanya). ekspresi: "", "sad", "happy", "shock", "think".

const INTRO := [
	["leo", "...uhuk! Asin... ini... pasir?", "shock"],
	["leo", "Kapalnya... hancur. Gue di mana?", "think"],
	["mind", "Liat kan. Kabur dari kota aja lo gagal.", ""],
	["leo", "...", "sad"],
	["mind", "Mereka bener. Lo nggak bisa apa-apa, Leo.", ""],
	["leo", "Mungkin. Tapi bentar lagi malem. Gue butuh tempat tidur.", "think"],
	["mind", "Emang lo bisa bikin?", ""],
	["leo", "Nggak tau. Coba dulu. Kumpulin kayu, batu, sama daun.", ""],
]

const FIRST_PICK := {
	"wood": [["mind", "Ranting doang. Bangga?", ""], ["leo", "Ini... awalnya.", "think"]],
	"stone": [["leo", "Berat juga. Bisa buat nahan tenda.", ""], ["mind", "Palingan juga roboh.", ""]],
	"leaf": [["leo", "Daunnya lebar. Cocok buat atap!", "happy"]],
}

const ALL_GATHERED := [
	["leo", "Bahannya cukup. Gue... beneran ngumpulin semuanya.", "happy"],
	["mind", "Ngumpulin doang gampang.", ""],
	["leo", "Ya udah. Sekarang gue bangun di tanah yang ditandain itu.", ""],
]

const NOT_ENOUGH := [["leo", "Bahannya belum cukup.", "think"]]

const BUILT := [
	["leo", "JADI! Tendanya berdiri!", "happy"],
	["mind", "...", ""],
	["leo", "Kenapa diem?", "think"],
	["mind", "...Miring dikit.", ""],
	["leo", "Miring, tapi berdiri. Gue yang bikin.", "happy"],
]

const NIGHT := [
	["leo", "Di kota, nggak pernah ada yang bilang gue bisa.", "sad"],
	["leo", "Termasuk gue sendiri.", "sad"],
	["mind", "Besok lo bakal gagal.", ""],
	["leo", "Bisa jadi. Tapi malem ini gue tidur di tempat buatan sendiri.", ""],
	["leo", "Besok... kita coba cari makan.", "happy"],
]

const FIRE_START := [
	["leo", "Pagi. Badan gue kaku semua. Semalem dingin banget.", "sad"],
	["mind", "Tenda doang nggak cukup. Kan udah dibilang.", ""],
	["leo", "Makanya sekarang bikin api. Kayu sama batu.", "think"],
]

const FIRE_DONE := [
	["leo", "NYALA! Gue bikin api!", "happy"],
	["mind", "Kebetulan.", ""],
	["leo", "Tiga kali gagal, keempat nyala. Itu bukan kebetulan.", "happy"],
]

const FOOD_START := [
	["leo", "Perut gue bunyi. Di pinggir air ada kerang.", "think"],
	["mind", "Di kota lo tinggal pesen. Di sini? Mati kelaparan.", ""],
	["leo", "Gue cari sendiri. Terus dibakar di api.", ""],
]

const FOOD_DONE := [
	["leo", "Hambar. Alot. ...Tapi enak.", "happy"],
	["leo", "Ini makanan pertama yang gue cari sendiri.", "happy"],
	["mind", "...Lumayan.", ""],
	["leo", "Barusan lo muji gue?", "shock"],
	["mind", "Nggak.", ""],
]

const NO_FARM_YET := [["leo", "Abis ini kayaknya gue harus mulai nanam sesuatu.", "think"]]

const LETTER_START := [
	["leo", "Ada botol ketimbun. Isinya sobekan surat.", "shock"],
	["leo", "'Leo, kalau lo baca ini...' Ini buat gue?!", "shock"],
	["mind", "Paling isinya orang ngetawain lo.", ""],
	["leo", "Cuma satu cara buat tau. Cari sisanya.", "think"],
]

const LETTER_DONE := [
	["leo", "'...gue nggak pernah nganggep lo gagal. Pulang kalau udah siap. - R'", "sad"],
	["leo", "Ternyata ada yang nungguin.", "happy"],
	["mind", "...", ""],
]

const CRAB_START := [
	["leo", "Ada kepiting ngintip dari lubang. Laper juga lo?", "think"],
	["mind", "Ngurus diri sendiri aja belum becus.", ""],
	["leo", "Dua kerang doang. Bisa.", ""],
]

const CRAB_DONE := [
	["leo", "Nih. Makan yang banyak, Capit.", "happy"],
	["leo", "Gue punya tetangga sekarang.", "happy"],
]

const GATE := [
	[["mind", "Lo belum bisa ke sana. Urusin diri lo dulu sekarang.", ""], ["leo", "...Iya. Nanti.", "sad"]],
	[["leo", "Pulaunya gede. Tapi gue harus mikirin diri gue dulu, baru jelajah.", "think"]],
]
