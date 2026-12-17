extends RefCounted
## Compact five-row display face for the art proofs. Labels are not game data.

const GLYPHS := {
	"A":"25755", "B":"65656", "C":"34443", "D":"65556", "E":"74647",
	"F":"74644", "G":"34553", "H":"55755", "I":"72227", "J":"11152",
	"K":"55655", "L":"44447", "M":"57755", "N":"57775", "O":"25552",
	"P":"65644", "Q":"25573", "R":"65655", "S":"34216", "T":"72222",
	"U":"55557", "V":"55552", "W":"55775", "X":"55255", "Y":"55222",
	"Z":"71247", "0":"75557", "1":"26227", "2":"71247", "3":"71217",
	"4":"55711", "5":"74617", "6":"64757", "7":"71122", "8":"75757",
	"9":"75713", "-":"00700", ".":"00002", "/":"11244", ":":"02020",
	" ":"00000", "+":"02720", "!":"22202", "?":"71202"
}
const GOLD := Color("ffdb72")
const PALE := Color("fff3c0")
const ICE := Color("b0d5ce")
const ROWS := {
	7: ["DIE LIEFERUNG", "3 KISTEN ZUM HOF", "LOHN  6 PFENNIG", "ANNEHMEN"],
	9: ["NEUES SPIEL", "FORTSETZEN", "BEENDEN"],
	10: ["WEITERSPIELEN", "SPEICHERN", "EINSTELLUNGEN", "HAUPTMENUE"],
	11: ["NEUER SPIELSTAND", "TAG 05  ABEND", "TAG 03  MORGEN", "ZURUECK"],
	12: ["TAG 05  ABEND", "TAG 03  MORGEN", "TAG 01  MITTAG", "ZURUECK"],
	13: ["MUSIK", "GERAEUSCHE", "UMGEBUNG", "HELLIGKEIT"],
	14: ["KAMMER AM MARKT", "2 PFENNIG PRO TAG", "MIETEN", "VERLASSEN"],
	16: ["EISENSCHLOSS", "MITTEL", "2 DIETRICHE", "VERSUCHEN"],
	17: ["WASD   LAUFEN", "E   BENUTZEN", "I   INVENTAR", "ESC   PAUSE"],
	18: ["DIEBSTAHL", "BUSSE  8 PFENNIG", "BEZAHLEN", "HAFT ANTRETEN"]
}


static func write(image: Image, x: int, y: int, label: String, ink: Color = PALE) -> void:
	var line := label.replace("ß", "SS").to_upper().replace("Ä", "AE").replace("Ü", "UE").replace("Ö", "OE")
	for ch: String in line:
		var glyph: String = GLYPHS.get(ch, GLYPHS["?"])
		for row: int in range(5):
			var bits := int(glyph[row])
			for col: int in range(3):
				if bits & (4 >> col):
					image.set_pixel(x + col, y + row, ink)
		x += 4


static func decorate(image: Image, n: int, label: String) -> void:
	if n == 1:
		for i: int in range(4):
			write(image, 51 + i * 46, 16, ["72", "58", "41", "12"][i])
		return
	if n == 6:
		write(image, 88, 116, "MEISTERIN", GOLD)
		write(image, 88, 130, "SUCHST DU ARBEIT?")
		write(image, 88, 140, "KOMM ZUR SCHMIEDE.", ICE)
		return
	if n == 8:
		image.fill_rect(Rect2i(44, 28, 62, 13), Color("21304a"))
		write(image, 49, 32, "STADTKARTE", GOLD)
		return
	if n != 9:
		write(image, 55, 33, label, GOLD)
	if n == 4:
		write(image, 90, 46, "WANDERER")
		write(image, 90, 64, "OHNE WOHNSITZ", ICE)
		write(image, 90, 74, "12 PFENNIG")
		for i: int in range(3):
			var at := 92 + i * 15
			write(image, 60, at, ["HUNGER", "DURST", "ENERGIE"][i])
			image.fill_rect(Rect2i(106, at, 90, 5), Color("100f1c"))
			image.fill_rect(Rect2i(107, at + 1, 68 - i * 16, 3), ICE)
	if n in [2, 3, 5, 15]:
		write(image, 159, 33, ["12/20", "STUFE 1", "12 PF", "WERKZEUG"][[2, 3, 5, 15].find(n)], ICE)
	if ROWS.has(n):
		var labels: Array = ROWS[n]
		for i: int in range(labels.size()):
			var x := 52 if n == 13 else 124 - str(labels[i]).length() * 2
			write(image, x, (99 if n == 9 else 50) + i * 22, labels[i], GOLD if i == 0 else PALE)
