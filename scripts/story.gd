extends RefCounted
## Semua teks Bab 1. Format baris: [siapa, teks, ekspresi]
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
