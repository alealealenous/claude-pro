extends RefCounted
## Daftar mission. Menambah mission baru: tambah entri di sini, teksnya di story.gd,
## lalu picu dengan start("id") di main.gd.
## need: bahan yang harus dipegang. at: tempat menekan A ("" = selesai otomatis).

const LIST := {
	"tent": {"title": "Bangun tenda", "optional": false, "need": {"wood": 6, "stone": 4, "leaf": 6}, "at": "tent"},
	"fire": {"title": "Api pertama", "optional": false, "need": {"wood": 4, "stone": 3}, "at": "fire"},
	"food": {"title": "Perut kosong", "optional": false, "need": {"shell": 4}, "at": "fire"},
	"letter": {"title": "Surat dalam botol", "optional": true, "need": {"paper": 3}, "at": ""},
	"friend": {"title": "Teman berbulu", "optional": true, "need": {}, "at": ""},
	"knife": {"title": "Pisau batu", "optional": false, "need": {"stone": 3, "wood": 2, "leaf": 2}, "at": "bench"},
	"axe": {"title": "Kapak pertama", "optional": false, "need": {"stone": 4, "wood": 3, "vine": 3}, "at": "bench"},
	"rod": {"title": "Pancing bambu", "optional": false, "need": {"bamboo": 3, "vine": 2}, "at": "bench"},
	"meet": {"title": "Asap di hutan", "optional": true, "need": {}, "at": ""},
	"teach": {"title": "Ajari Nilo nulis", "optional": true, "need": {}, "at": "nilo"},
	"fishmom": {"title": "Lauk buat Bu Sani", "optional": true, "need": {"fish": 3}, "at": "sani"},
	"roof": {"title": "Atap bocor", "optional": true, "need": {"wood": 6, "leaf": 4}, "at": "karu"},
	"crab": {"title": "Tetangga bercapit", "optional": true, "need": {"shell": 2}, "at": "crab"},
}

const LABEL := {"wood": "Kayu", "stone": "Batu", "leaf": "Daun", "shell": "Kerang", "paper": "Sobekan", "worm": "Cacing", "bamboo": "Bambu", "vine": "Rambat", "fish": "Ikan"}
const PLACE := {"tent": "bangun tenda", "fire": "di api unggun", "crab": "taruh di lubang", "nilo": "temui Nilo", "sani": "kasih ke Bu Sani", "karu": "bantu Pak Karu"}

const ITEM_NAME := {"wood": "Kayu", "stone": "Batu", "leaf": "Daun", "shell": "Kerang", "paper": "Sobekan surat", "worm": "Cacing", "bamboo": "Bambu", "vine": "Tanaman rambat", "fish": "Ikan", "knife": "Pisau batu", "axe": "Kapak batu", "rod": "Pancing bambu"}
const ITEM_DESC := {
	"bamboo": "Ringan tapi kuat. Ditebang pakai pisau. Bahan pancing.",
	"vine": "Serat yang alot, enak buat tali. Dipotong pakai pisau.",
	"fish": "Hasil mancing sendiri. Nanti bisa dimasak.",
	"knife": "Pisau batu buatan Leo. Buat motong bambu dan rambat.",
	"axe": "Kapak batu buatan Leo. Buat nebang tunggul.",
	"rod": "Pancing buatan Leo. Buat mancing di tepi air.",
	"wood": "Ranting kering dari pantai. Bahan tenda dan api. Muncul lagi tidak lama setelah diambil.",
	"stone": "Batu bulat seukuran kepalan. Buat menahan tenda dan melingkari api.",
	"leaf": "Daun lebar yang lentur. Dijadikan atap tenda.",
	"shell": "Kerang dari tepi air. Bisa dibakar buat makan, atau dibagi ke tetangga bercapit.",
	"paper": "Potongan surat basah. Tulisannya cuma kebaca kalau lengkap.",
	"worm": "Digali dari gundukan yang bergerak. Ayam dan bebek suka banget.",
}
const TOOLS := ["knife", "axe", "rod"]
const DESC := {
	"meet": "Ternyata Leo nggak sendirian. Ada satu keluarga yang hidup terpencil di tengah pulau.",
	"teach": "Nilo belum pernah kenal huruf. Temui dia di desa dan ajari nulis namanya.",
	"fishmom": "Bawakan 3 ikan buat Bu Sani di desa.",
	"roof": "Atap pondok Pak Karu bocor. Butuh kayu dan daun.",
	"knife": "Batu diasah, diikat daun ke gagang kayu. Rakit di meja kerja. Bisa motong bambu dan tanaman rambat.",
	"axe": "Lebih berat dari pisau. Rakit di meja kerja. Bisa nebang tunggul, dapat kayu banyak.",
	"rod": "Bambu lentur dan serat rambat. Rakit di meja kerja. Berdiri di tepi air, tekan A, tarik saat ada tanda seru.",
	"tent": "Tempat tidur pertama Leo. Kumpulin bahan, lalu bangun di tanah bertanda di rumput.",
	"fire": "Malam di pulau dingin. Susun kayu dan batu di dekat tenda.",
	"food": "Perut sudah bunyi. Cari kerang di tepi air, lalu bakar di api unggun.",
	"letter": "Ada surat terpotong-potong terkubur di pasir. Gali gundukan cacing buat cari sisanya.",
	"crab": "Bawa 2 kerang ke rumah si kepiting. Petunjuk: di kanan bangkai kapal. Kakinya kering, jadi bukan lubang paling dekat ombak. Dia takut bayangan, jadi bukan yang paling dekat hutan.",
	"friend": "Dekati ayam atau bebek, kejar sampai capek, lalu tawari cacing. Jangan menyerah kalau ditolak.",
}
