extends RefCounted
## Semua teks cerita. Baris: [siapa, teks, ekspresi]; siapa "leo" atau "mind".
## Pilihan: ["choice", [{"text": "...", "confidence": 5, "then": [baris]}]].

const INTRO := [
	["leo", "Uhuk! Uhuk... asin banget. Eh... ini pasir?", "shock"],
	["leo", "Kapal gue mana? Hancur?! Aduh... gue di mana, sih?", "shock"],
	["mind", "Nah, kan. Kabur dari kota aja gagal. Hebat banget lo.", ""],
	["choice", [
		{"text": "Berisik. Gue masih hidup, itu dulu.", "confidence": 3, "then": [["mind", "Hidup. Buat apa coba?", ""]]},
		{"text": "...Iya sih. Gue emang payah.", "confidence": 0, "then": [["mind", "Akhirnya jujur juga.", ""]]},
	]],
	["leo", "Ah, udahlah. Bentar lagi gelap, gue butuh tempat tidur.", "think"],
	["mind", "Emang bisa? Lo? Bikin tenda?", ""],
	["leo", "Nggak tau! ...Tapi ya dicoba dulu, lah.", ""],
]

const NOT_ENOUGH := [["leo", "Hmm... bahannya belum cukup nih.", "think"]]

const BUILT := [
	["leo", "WOY! Berdiri! Tendanya berdiri, dong!", "happy"],
	["mind", "...", ""],
	["leo", "Lho, kok diem? Kaget, ya?", "think"],
	["mind", "...Miring, tuh.", ""],
	["leo", "Ya miring dikit. Tapi ini gue yang bikin. Gue!", "happy"],
]

const FIRE_START := [
	["leo", "Eh, tapi kalau malem pasti dingin banget di sini...", "think"],
	["mind", "Tenda doang mana cukup. Mikir, dong.", ""],
	["leo", "Iya, iya. Bikin api. Kayu sama batu, gampang... kayaknya.", ""],
]

const FIRE_DONE := [
	["leo", "NYALA! Nyala, nyala, nyala!", "happy"],
	["mind", "Halah. Kebetulan itu.", ""],
	["leo", "Gagal tiga kali, yang keempat nyala. Kebetulan dari mana?", "happy"],
]

const FOOD_START := [
	["leo", "Aduh... perut gue konser. Di pinggir air ada kerang, tuh.", "think"],
	["mind", "Di kota tinggal pencet, dateng. Di sini? Kelaperan lo.", ""],
	["leo", "Ya gue cari sendiri. Terus gue bakar. Beres.", ""],
]

const FOOD_DONE := [
	["leo", "Hmm. Hambar. Alot. ...Tapi kok enak, ya?", "happy"],
	["leo", "Ini makanan pertama yang gue cari sendiri, tau.", "happy"],
	["mind", "...Lumayan.", ""],
	["leo", "Hah?! Barusan lo muji gue?", "shock"],
	["mind", "Nggak. Salah denger lo.", ""],
]

const NO_FARM_YET := [["leo", "Abis ini... kayaknya enak juga kalau nanam sesuatu.", "think"]]

const LETTER_START := [
	["leo", "Lho, ada botol ketimbun. Isinya... sobekan surat?", "shock"],
	["leo", "\"Leo, kalau lo baca ini...\" Hah? Ini buat gue?!", "shock"],
	["mind", "Paling isinya orang ngetawain lo.", ""],
	["leo", "Ya cuma satu cara buat tau. Cari sisanya.", "think"],
]

const LETTER_DONE := [
	["leo", "\"Gue nggak pernah nganggep lo gagal. Pulang kalau udah siap. - R\"", "sad"],
	["leo", "...Ternyata ada yang nungguin gue.", "happy"],
	["mind", "...", ""],
]

const CRAB_START := [
	["leo", "Ada kepiting ngintip, terus ngumpet. Laper kayaknya.", "think"],
	["leo", "Tapi lubangnya banyak... yang mana rumah dia, ya?", "think"],
	["leo", "Tadi dia lari ke arah kanan bangkai kapal. Terus kakinya kering banget.", ""],
	["leo", "Berarti bukan yang paling deket ombak. Dan dia kabur dari bayangan pohon...", "think"],
	["mind", "Sok detektif. Paling juga salah lubang.", ""],
	["leo", "Liat aja. Cari dua kerang, terus gue temuin rumahnya.", "happy"],
]

const CRAB_DONE := [
	["leo", "Nih, makan yang banyak, Capit.", "happy"],
	["leo", "Asik... gue punya tetangga!", "happy"],
]

const GATE := [
	[["mind", "Mau ke mana? Urus diri lo dulu, gih.", ""], ["leo", "...Iya, iya. Nanti.", "sad"]],
	[["leo", "Pulaunya gede juga. Tapi beresin diri sendiri dulu, baru jelajah.", "think"]],
]

const FRIEND_START := [
	["leo", "Ayam! Eh, bebek juga! Kalau jinak, gue ada temen, nih.", "happy"],
	["mind", "Liat muka lo aja mereka kabur.", ""],
	["leo", "Makanya disogok makanan. Gali cacing dulu, terus kejar pelan-pelan.", "think"],
]

const FIRST_REFUSE := [["leo", "Ditolak, cuy. ...Wajar sih, baru kenal. Coba lagi.", "sad"]]

const FRIEND_DONE := [
	["leo", "Eh, dia ngikutin! Gue nggak maksa, lho. Dia yang mau.", "happy"],
	["mind", "...Ada juga yang percaya sama lo.", ""],
]

const SEASON_LINES := [
	[["leo", "Wah, bunga mekar! Udah semi lagi.", "happy"]],
	[["leo", "Buset, panas banget. Musim panas, nih.", "think"]],
	[["leo", "Daunnya pada rontok... udah musim gugur.", "think"]],
	[["leo", "Brrr! Salju?! Di pulau? Gue harus siap-siap!", "shock"]],
]

const JOURNAL_SMALL := [
	"Nggak ada yang wah sih. Tapi gue masih di sini, dan gue nggak nyerah.",
	"Hari ini gue nyoba lagi. Udah, itu aja. Dan itu dihitung.",
	"Gue jalan keliling pantai, dan nggak sepanik kemarin.",
]

## Perdebatan malam: bisikan, lalu pemain memilih jawabannya.
const DEBATES := [
	["Halah, gitu doang ditulis. Orang lain mah udah bisa dari dulu.",
		[["Orang lain bukan gue. Gue lawannya gue yang kemarin.", 5, "...Sok bijak."],
		["Mungkin. Tapi hari ini gue tetep ngelakuin.", 3, "Ya, ya. Liat besok."],
		["...Iya juga, ya.", 0, "Nah. Tidur sana."]]],
	["Besok juga gagal. Lo tau kan, ujungnya selalu gitu?",
		[["Kalau gagal ya diulang. Gampang.", 5, "Kok lo jadi ngeyel, sih?"],
		["Bisa jadi. Tapi gue mau tau dulu.", 3, "Terserah."],
		["Gue takut, jujur aja.", 2, "...Tumben lo ngaku."]]],
	["Di kota nggak ada yang nyariin lo, tau. Nggak ada.",
		[["Ya udah. Gue yang nyariin diri gue sendiri.", 5, "..."],
		["Lo nggak tau itu. Lo cuma nebak.", 4, "Sialan. Pinter juga lo."],
		["...Mungkin emang nggak ada.", 0, "Kan. Gue bilang juga."]]],
	["Lo tuh cuma pura-pura bisa. Nanti juga ketauan.",
		[["Tendanya berdiri. Itu nggak pura-pura.", 5, "...Oke, yang itu gue kalah."],
		["Pura-pura sambil belajar, lama-lama bisa.", 3, "Licik juga."],
		["Gimana kalau bener?", 1, "Pikirin aja semaleman."]]],
]

static func journal(day: int, wins: Array) -> Array:
	var win: String = "Gue berhasil: %s!" % ", ".join(wins) if not wins.is_empty() else JOURNAL_SMALL[day % JOURNAL_SMALL.size()]
	var debate: Array = DEBATES[(day - 1) % DEBATES.size()]
	var options: Array = debate[1].map(func(o: Array) -> Dictionary:
		return {"text": o[0], "confidence": o[1], "then": [["mind", o[2], ""]]})
	return [
		["leo", "Jurnal, hari ke-%d. Hmm... apa ya? Oh. %s" % [day, win], "think"],
		["mind", debate[0], ""],
		["choice", options],
		["leo", "Udah ah. Tidur. Besok kita lanjut.", "happy"],
	]

const KNIFE_START := [
	["leo", "Tangan gue lecet matahin ranting mulu. Butuh pisau, nih.", "think"],
	["mind", "Lo? Bikin pisau? Yang ada jari lo ilang.", ""],
	["leo", "Makanya pelan-pelan. Rakit di meja kayu deket tenda.", ""],
]

const KNIFE_DONE := [
	["leo", "Tajem! Beneran tajem, woy!", "happy"],
	["mind", "...Awas jarinya.", ""],
	["leo", "Cie, khawatir.", "happy"],
	["mind", "Apaan sih.", ""],
]

const AXE_START := [["leo", "Kalau pisau bisa, kapak juga bisa, dong? Tunggul-tunggul itu sayang banget.", "think"]]

const AXE_DONE := [
	["leo", "HAH! Sekali tebas, kebelah!", "happy"],
	["mind", "Otot lo yang kebelah besok.", ""],
	["leo", "Biarin. Pegel tanda kerja.", ""],
]

const ROD_START := [["leo", "Ikan lompat-lompat mulu, kayak ngeledek. Gue bikin pancing, deh.", "think"]]

const ROD_DONE := [
	["leo", "Pancing jadi! Sekarang tinggal sabar.", "happy"],
	["mind", "Sabar? Lo?", ""],
	["leo", "Iya. Lagi belajar.", ""],
]

const FIRST_FISH := [
	["leo", "DAPET! Gue dapet ikan!", "happy"],
	["mind", "...Gede juga.", ""],
]

# ---- keluarga di tengah pulau ----
const VILLAGE_FOUND := [
	["leo", "Jalan setapaknya panjang banget... eh. Itu asap?!", "shock"],
	["karu", "HEH! Siapa?! Kamu... orang?", ""],
	["leo", "Santai, Pak! Saya cuma kesasar. Kapal saya pecah.", "shock"],
	["sani", "Kapal... itu apa, Pak?", ""],
	["karu", "Nggak tau. Dari dulu di sini cuma kita bertiga.", ""],
	["nilo", "Bajunya aneh! Kamu jatuh dari langit, ya?", ""],
	["mind", "Liat. Mereka juga bingung liat lo.", ""],
	["choice", [
		{"text": "Saya Leo. Boleh kenalan?", "confidence": 5, "then": [["karu", "Leo... Saya Karu. Ini Sani, itu Nilo.", ""]]},
		{"text": "Maaf ganggu... saya pergi aja.", "confidence": 0, "then": [["sani", "Eh, jangan! Makan dulu. Kamu kurus.", ""], ["karu", "Saya Karu. Ini Sani, itu Nilo.", ""]]},
	]],
	["leo", "Mereka nggak pernah sekolah, nggak kenal tulisan... tapi bisa hidup di sini.", "think"],
	["leo", "Mungkin gue bisa bantu. Sambil belajar juga dari mereka.", "happy"],
]

const TEACH_DONE := [
	["nilo", "Kak, coret-coret di kertasmu itu apa?", ""],
	["leo", "Ini huruf. Mau bisa nulis nama sendiri?", "happy"],
	["mind", "Lo? Ngajarin orang? Ngaco.", ""],
	["choice", [
		{"text": "Pelan-pelan. Mulai dari N.", "confidence": 6, "then": [["nilo", "N... I... L... O. ITU AKU?!", ""], ["leo", "Itu kamu!", "happy"]]},
		{"text": "Nih, hafalin semua huruf!", "confidence": 1, "then": [["nilo", "Pusing, Kak...", ""], ["leo", "Eh, maaf. Satu-satu, deh. N dulu.", "think"], ["nilo", "N... I... L... O. Itu aku?!", ""]]},
	]],
	["sani", "Anak saya... bisa gambar namanya...", ""],
	["mind", "...Oke. Itu keren.", ""],
]

const FISHMOM_DONE := [
	["sani", "Ikan sebanyak ini? Kamu yang tangkap?", ""],
	["leo", "Pake pancing bikinan sendiri, Bu.", "happy"],
	["sani", "Pancing... ajari bapaknya Nilo, ya. Dia pakai tangan terus.", ""],
]

const ROOF_DONE := [
	["karu", "Atapnya nggak bocor lagi. Kamu... bisa diandalkan.", ""],
	["leo", "...Bisa diandalkan?", "shock"],
	["leo", "Baru kali ini ada yang ngomong gitu ke gue.", "sad"],
	["mind", "Jangan nangis. Malu.", ""],
]

const CHATTER := {
	"karu": [["karu", "Bintang yang itu muncul, berarti mau ujan. Bapak saya yang ajari.", ""]],
	"sani": [["sani", "Daun yang pahit itu buat obat. Jangan dimakan banyak-banyak.", ""]],
	"nilo": [["nilo", "Kak Leo! Aku udah nulis N di pasir, seratus kali!", ""]],
}
