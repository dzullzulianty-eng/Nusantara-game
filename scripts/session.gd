extends RefCounted
static var mode := "bebas"
static var level := "normal"
static var mission := 0
static var resume := false
static var faction := "majapahit"
static var enemy := "sunda"
# judul, pemain, lawan, tingkat AI, syarat, teks (skenario rekaan berlatar periode)
const MISSIONS := [
	["Bandar Selat", "sriwijaya", "mataram", "mudah", "bandar", "Abad ke-8: Pelabuhan, Pasar, 60 emas"],
	["Candi Medang", "mataram", "sriwijaya", "mudah", "candi", "Abad ke-9: dirikan Candi"],
	["Benteng Pakuan", "sunda", "majapahit", "", "tahan", "Abad ke-15: tahan 5 gelombang"],
	["Panji Majapahit", "majapahit", "sunda", "normal", "hancur", "Abad ke-14: rebut lumbung lawan"]]
