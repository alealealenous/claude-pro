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
	"crab": {"title": "Tetangga bercapit", "optional": true, "need": {"shell": 2}, "at": "crab"},
}

const LABEL := {"wood": "Kayu", "stone": "Batu", "leaf": "Daun", "shell": "Kerang", "paper": "Sobekan", "worm": "Cacing"}
const PLACE := {"tent": "bangun tenda", "fire": "di api unggun", "crab": "taruh di lubang"}

const ITEM_NAME := {"wood": "Kayu", "stone": "Batu", "leaf": "Daun", "shell": "Kerang", "paper": "Sobekan surat", "worm": "Cacing"}
const ITEM_DESC := {
	"wood": "Ranting kering dari pantai. Bahan tenda dan api. Muncul lagi tidak lama setelah diambil.",
	"stone": "Batu bulat seukuran kepalan. Buat menahan tenda dan melingkari api.",
	"leaf": "Daun lebar yang lentur. Dijadikan atap tenda.",
	"shell": "Kerang dari tepi air. Bisa dibakar buat makan, atau dibagi ke tetangga bercapit.",
	"paper": "Potongan surat basah. Tulisannya cuma kebaca kalau lengkap.",
	"worm": "Digali dari gundukan yang bergerak. Ayam dan bebek suka banget.",
}
const DESC := {
	"tent": "Tempat tidur pertama Leo. Kumpulin bahan, lalu bangun di tanah bertanda di rumput.",
	"fire": "Malam di pulau dingin. Susun kayu dan batu di dekat tenda.",
	"food": "Perut sudah bunyi. Cari kerang di tepi air, lalu bakar di api unggun.",
	"letter": "Ada surat terpotong-potong terkubur di pasir. Gali gundukan cacing buat cari sisanya.",
	"crab": "Kepiting di lubang kelihatan lapar. Taruh kerang di depan lubangnya.",
	"friend": "Dekati ayam atau bebek, kejar sampai capek, lalu tawari cacing. Jangan menyerah kalau ditolak.",
}
