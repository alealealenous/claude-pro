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
