class_name Food
# Everything you can eat: its German noun, its name in English, what it costs and how
# much hunger it takes off. Its picture is images/food/<name>.png.
#
# "one" and "many" are how the English text counts it. Whatever is "raw" has to be cooked
# before you can eat it.

const ALL: Dictionary = {
	# Something small, which hardly fills you up
	"lemon": { "article": "die", "noun": "Zitrone", "price": 2, "fills": 1, "one": "a lemon", "many": "%d lemons" },
	"onion": { "article": "die", "noun": "Zwiebel", "price": 2, "fills": 1, "one": "an onion", "many": "%d onions" },
	"mushroom": { "article": "der", "noun": "Pilz", "price": 2, "fills": 1, "one": "a mushroom", "many": "%d mushrooms" },
	"strawberry": { "article": "die", "noun": "Erdbeere", "price": 2, "fills": 1, "one": "a strawberry", "many": "%d strawberries" },
	"cookie": { "article": "der", "noun": "Keks", "price": 2, "fills": 1, "one": "a cookie", "many": "%d cookies" },
	"water": { "article": "das", "noun": "Wasser", "price": 2, "fills": 1, "one": "a bottle of water", "many": "%d bottles of water" },
	"tea": { "article": "der", "noun": "Tee", "price": 2, "fills": 1, "one": "a cup of tea", "many": "%d cups of tea" },
	"coffee": { "article": "der", "noun": "Kaffee", "price": 2, "fills": 1, "one": "a cup of coffee", "many": "%d cups of coffee" },

	# Something light
	"apple": { "article": "der", "noun": "Apfel", "price": 2, "fills": 2, "one": "an apple", "many": "%d apples" },
	"pear": { "article": "die", "noun": "Birne", "price": 2, "fills": 2, "one": "a pear", "many": "%d pears" },
	"banana": { "article": "die", "noun": "Banane", "price": 2, "fills": 2, "one": "a banana", "many": "%d bananas" },
	"orange": { "article": "die", "noun": "Orange", "price": 2, "fills": 2, "one": "an orange", "many": "%d oranges" },
	"cherries": { "article": "die", "noun": "Kirschen", "plural": true, "price": 2, "fills": 2, "one": "a bag of cherries", "many": "%d bags of cherries" },
	"carrot": { "article": "die", "noun": "Karotte", "price": 2, "fills": 2, "one": "a carrot", "many": "%d carrots" },
	"tomato": { "article": "die", "noun": "Tomate", "price": 2, "fills": 2, "one": "a tomato", "many": "%d tomatoes" },
	"cucumber": { "article": "die", "noun": "Gurke", "price": 2, "fills": 2, "one": "a cucumber", "many": "%d cucumbers" },
	"pepper": { "article": "die", "noun": "Paprika", "price": 2, "fills": 2, "one": "a bell pepper", "many": "%d bell peppers" },
	"broccoli": { "article": "der", "noun": "Brokkoli", "price": 2, "fills": 2, "one": "a head of broccoli", "many": "%d heads of broccoli" },
	"corn": { "article": "der", "noun": "Mais", "price": 2, "fills": 2, "one": "an ear of corn", "many": "%d ears of corn" },
	"potato": { "article": "die", "noun": "Kartoffel", "raw": true, "price": 2, "fills": 2, "one": "a potato", "many": "%d potatoes" },
	"egg": { "article": "das", "noun": "Ei", "raw": true, "price": 2, "fills": 2, "one": "an egg", "many": "%d eggs" },
	"roll": { "article": "das", "noun": "Brötchen", "price": 2, "fills": 2, "one": "a roll", "many": "%d rolls" },
	"pretzel": { "article": "die", "noun": "Brezel", "price": 2, "fills": 2, "one": "a pretzel", "many": "%d pretzels" },
	"croissant": { "article": "das", "noun": "Croissant", "price": 2, "fills": 2, "one": "a croissant", "many": "%d croissants" },
	"ice_cream": { "article": "das", "noun": "Eis", "price": 2, "fills": 2, "one": "an ice cream", "many": "%d ice creams" },
	"juice": { "article": "der", "noun": "Saft", "price": 2, "fills": 2, "one": "a carton of juice", "many": "%d cartons of juice" },

	# Something bigger
	"tuna": { "article": "der", "noun": "Thunfisch", "price": 4, "fills": 3, "one": "a can of tuna", "many": "%d cans of tuna" },
	"bread": { "article": "das", "noun": "Brot", "price": 4, "fills": 3, "one": "a loaf of bread", "many": "%d loaves of bread" },
	"cheese": { "article": "der", "noun": "Käse", "price": 4, "fills": 3, "one": "a piece of cheese", "many": "%d pieces of cheese" },
	"butter": { "article": "die", "noun": "Butter", "price": 3, "fills": 2, "one": "a pack of butter", "many": "%d packs of butter" },
	"milk": { "article": "die", "noun": "Milch", "price": 3, "fills": 2, "one": "a carton of milk", "many": "%d cartons of milk" },
	"grapes": { "article": "die", "noun": "Trauben", "plural": true, "price": 3, "fills": 2, "one": "a bunch of grapes", "many": "%d bunches of grapes" },
	"cabbage": { "article": "der", "noun": "Kohl", "price": 3, "fills": 2, "one": "a cabbage", "many": "%d cabbages" },
	"canned_soup": { "article": "die", "noun": "Suppe", "price": 4, "fills": 3, "one": "a can of soup", "many": "%d cans of soup" },
	"muesli": { "article": "das", "noun": "Müsli", "price": 4, "fills": 3, "one": "a box of muesli", "many": "%d boxes of muesli" },
	"noodles": { "article": "die", "noun": "Nudeln", "plural": true, "raw": true, "price": 3, "fills": 3, "one": "a pack of noodles", "many": "%d packs of noodles" },
	"rice": { "article": "der", "noun": "Reis", "raw": true, "price": 3, "fills": 3, "one": "a bag of rice", "many": "%d bags of rice" },
	"jam": { "article": "die", "noun": "Marmelade", "price": 3, "fills": 2, "one": "a jar of jam", "many": "%d jars of jam" },
	"honey": { "article": "der", "noun": "Honig", "price": 3, "fills": 2, "one": "a jar of honey", "many": "%d jars of honey" },
	"pickles": { "article": "die", "noun": "Gewürzgurken", "plural": true, "price": 3, "fills": 2, "one": "a jar of pickles", "many": "%d jars of pickles" },
	"chocolate": { "article": "die", "noun": "Schokolade", "price": 3, "fills": 2, "one": "a bar of chocolate", "many": "%d bars of chocolate" },
	"cake": { "article": "der", "noun": "Kuchen", "price": 4, "fills": 3, "one": "a piece of cake", "many": "%d pieces of cake" },
	"fries": { "article": "die", "noun": "Pommes", "plural": true, "price": 4, "fills": 3, "one": "a portion of fries", "many": "%d portions of fries" },

	# A whole meal
	"sausage": { "article": "die", "noun": "Wurst", "raw": true, "price": 6, "fills": 5, "one": "a sausage", "many": "%d sausages" },
	"meat": { "article": "das", "noun": "Fleisch", "raw": true, "price": 7, "fills": 6, "one": "a piece of meat", "many": "%d pieces of meat" },
	"fish": { "article": "der", "noun": "Fisch", "raw": true, "price": 6, "fills": 5, "one": "a fish", "many": "%d fish" },
	"eggs": { "article": "die", "noun": "Eier", "plural": true, "raw": true, "price": 5, "fills": 4, "one": "a box of eggs", "many": "%d boxes of eggs" },
	"ham": { "article": "der", "noun": "Schinken", "price": 5, "fills": 4, "one": "a ham", "many": "%d hams" },
	"bratwurst": { "article": "die", "noun": "Bratwurst", "price": 5, "fills": 4, "one": "a bratwurst in a roll", "many": "%d bratwursts in rolls" },
	"chicken": { "article": "das", "noun": "Hähnchen", "price": 7, "fills": 5, "one": "a chicken leg", "many": "%d chicken legs" },
	"doner": { "article": "der", "noun": "Döner", "price": 7, "fills": 5, "one": "a doner", "many": "%d doners" },
	"pizza": { "article": "die", "noun": "Pizza", "price": 6, "fills": 4, "one": "a slice of pizza", "many": "%d slices of pizza" },
}

# What some food looks like in the pan. The rest looks the same.
const COOKED: Dictionary = { "egg": "fried_egg", "eggs": "fried_egg", "noodles": "cooked_noodles", "rice": "cooked_rice" }
const GENDERS: Dictionary = { "der": "masculine", "die": "feminine", "das": "neuter" }
const DRINKS: Array[String] = ["water", "tea", "coffee", "juice", "milk"]
const CAT_LIKES: Array[String] = ["tuna", "fish", "ham", "milk"]

# The store has different food every day, but always this many of each size.
const STOCK: Dictionary = { "small": 1, "light": 3, "big": 2, "meal": 2 }


static func picture(item: String) -> Texture2D:
	return load("res://heimatlos/images/food/%s.png" % item)


# "canned_soup" is "canned soup" in a sentence.
static func english(item: String) -> String:
	return item.replace("_", " ")


# "den Apfel", for what you do with it.
static func accusative(item: String) -> String:
	var article: String = ALL[item]["article"]
	return "%s %s" % ["den" if article == "der" else article, ALL[item]["noun"]]


static func amount(item: String, how_many: int) -> String:
	return ALL[item]["one"] if how_many == 1 else ALL[item]["many"] % how_many


static func is_raw(item: String) -> bool:
	return ALL[item].has("raw")


# "feminine", or "plural" for something like Trauben.
static func gender(item: String) -> String:
	return "plural" if ALL[item].has("plural") else GENDERS[ALL[item]["article"]]


# The color of its gender, for its label.
static func color(item: String) -> Color:
	return Palette.of("plural" if ALL[item].has("plural") else ALL[item]["article"])[0]


static func size(item: String) -> String:
	if ALL[item]["fills"] == 1:
		return "small"
	if ALL[item]["price"] == 2:
		return "light"
	return "big" if ALL[item]["price"] < 5 else "meal"


static func pick_stock() -> Array:
	var stock: Array = []
	for of_size: String in STOCK:
		var fitting: Array = ALL.keys().filter(func(item: String) -> bool: return size(item) == of_size)
		fitting.shuffle()
		stock.append_array(fitting.slice(0, STOCK[of_size]))
	return stock
