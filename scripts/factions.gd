extends RefCounted
# Blok DATA berformat JSON (dibaca juga oleh tools/audit.py)
const DATA := {
"majapahit":{"nama":"Majapahit","periode":"1293 - ±1527 M","warna":"b3261e","dasar":"a23c24","dinding":"8a5a34","atap":"8a2a14","gaya":"tumpang","panggung":0,"topi":[0.46,0.1,0.46],"topiw":"e8b83a","sezaman":["sunda"],
"g":{"makanan":1.15,"kayu":0.95,"batu":1.0,"emas":1.0},"m":{"penjaga":[1.15,1],"khusus":[1.15,1],"perang":[1,1.1],"panah":[0.95,1]},"unik":{"khusus":"Bhayangkara","perang":"Jong Perang"},"info":"Makanan +15%, kayu -5% | Pasukan elit kuat, pemanah lemah","spesial":["Cetbang","Kapal perang +30% serangan"]},
"sriwijaya":{"nama":"Sriwijaya","periode":"abad ke-7 - 13 M","warna":"7a1f6e","dasar":"5a3a22","dinding":"b08a50","atap":"3a2414","gaya":"pelana","panggung":0.7,"topi":[0.22,0.3,0.22],"topiw":"e8b83a","sezaman":["mataram","sunda"],
"g":{"makanan":1.0,"kayu":1.0,"batu":0.9,"emas":1.2},"m":{"angkut":[1.25,1],"perang":[1.15,1],"tombak":[0.95,1],"pedang":[0.95,1]},"unik":{"penjaga":"Pengawal Datu","perang":"Perahu Perang Datu"},"info":"Emas +20%, batu -10% | Armada kuat, infanteri lemah","spesial":["Bea Selat","Pelabuhan +8 emas/10 dtk"]},
"mataram":{"nama":"Mataram Kuno","periode":"±732 - 1016 M","warna":"b06a12","dasar":"77726a","dinding":"8d877c","atap":"5b4636","gaya":"stupa","panggung":0,"topi":[0.2,0.22,0.2],"topiw":"1a120c","sezaman":["sriwijaya","sunda"],
"g":{"makanan":1.05,"kayu":1.0,"batu":1.2,"emas":0.95},"m":{"tombak":[1.15,1],"penjaga":[1.1,1],"perang":[0.85,1],"angkut":[0.85,1]},"unik":{"penjaga":"Pengawal Rakai"},"info":"Batu +20%, emas -5% | Tombak tangguh, kapal lemah","spesial":["Teknik Candi","Bangun 30% lebih cepat"]},
"sunda":{"nama":"Sunda","periode":"±669 - 1579 M","warna":"1f6b3a","dasar":"6b5a38","dinding":"c2a46a","atap":"15110d","gaya":"pelana","panggung":0.45,"topi":[0.34,0.08,0.34],"topiw":"14213d","sezaman":["majapahit","sriwijaya","mataram"],
"g":{"makanan":1.05,"kayu":1.2,"batu":1.0,"emas":0.9},"m":{"panah":[1,1.15],"pedang":[1.1,1],"kuda":[0.9,1],"perang":[0.95,1]},"unik":{"khusus":"Pengawal Pakuan"},"info":"Kayu +20%, emas -10% | Pemanah & pedang kuat, berkuda lemah","spesial":["Parit Pakuan","Armor bangunan +5"]}}
# AKHIR
const TECH := {
"tani":["Ekonomi","Pertanian","Sawah +25%",{"kayu":60}],
"kumpul":["Ekonomi","Kumpul Pangan","Angkut +5, pelabuhan +3",{"kayu":50}],
"tebang":["Ekonomi","Penebangan","Kayu +25%",{"makanan":60}],
"tambang":["Ekonomi","Pertambangan","Batu & emas +25%",{"kayu":80}],
"dagang":["Ekonomi","Perdagangan","Pasar memberi 8 emas",{"makanan":80,"kayu":40}],
"senjata":["Militer","Senjata","Serangan +15%",{"makanan":80,"emas":40}],
"pertahanan":["Militer","Pertahanan","Armor bangunan +5",{"batu":80}],
"armor":["Militer","Armor","Armor prajurit +2",{"kayu":60,"emas":40}],
"formasi":["Militer","Formasi","Kotak +2 armor, Baji +10% serang",{"makanan":100}],
"kapal":["Militer","Kekuatan Kapal","HP & serang kapal +25%",{"kayu":120,"emas":30}],
"bangun":["Budaya","Pembangunan","Bangun 50% lebih cepat",{"kayu":70}],
"didik":["Budaya","Pendidikan","Riset 20% lebih murah",{"emas":40}],
"jalan":["Budaya","Infrastruktur","Penduduk 20% lebih cepat",{"batu":60}],
"monumen":["Budaya","Monumental","Perlu Candi: +10 warga, +5 emas",{"batu":100,"emas":60}]}
static var ids := ["", ""]
static var tech := [{}, {}]
static var age := [0, 0]
const AGES := ["Zaman Desa", "Zaman Kerajaan", "Zaman Keemasan"]

static func info(s: int) -> Dictionary:
	return DATA.get(ids[s], {})
static func knows(s: int, t: String) -> bool:
	return tech[s].has(t)
static func title(s: int, k: String, d: String) -> String:
	return info(s).get("unik", {}).get(k, d)
static func gather(s: int, res: String) -> float:
	var t: String = {"makanan":"tani","kayu":"tebang","batu":"tambang","emas":"tambang"}.get(res, "")
	return info(s).get("g", {}).get(res, 1.0) * (1.25 if knows(s, t) else 1.0)
static func unit(s: int, k: String) -> Array:
	var m: Array = info(s).get("m", {}).get(k, [1.0, 1.0])
	var fleet: float = 1.25 if k in ["angkut", "perang"] and knows(s, "kapal") else 1.0
	var gun: float = 1.3 if k == "perang" and ids[s] == "majapahit" and knows(s, "khas") else 1.0
	return [m[0] * fleet, m[1] * fleet * gun * (1.15 if knows(s, "senjata") else 1.0)]
static func armor(s: int, form: int) -> int:
	return (2 if knows(s, "armor") else 0) + (2 if knows(s, "formasi") and form == 1 else 0)
static func wall(s: int) -> int:
	return (5 if knows(s, "pertahanan") else 0) + (5 if ids[s] == "sunda" and knows(s, "khas") else 0)
static func build_rate() -> float:
	return (1.5 if knows(0, "bangun") else 1.0) * (1.3 if ids[0] == "mataram" and knows(0, "khas") else 1.0)
static func price(id: String) -> Dictionary:
	var base: Dictionary = {"makanan":100,"emas":60} if id == "khas" else TECH[id][3]
	var out := {}
	for k in base:
		out[k] = int(base[k] * (0.8 if knows(0, "didik") else 1.0))
	return out
