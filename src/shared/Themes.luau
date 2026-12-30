--!nonstrict
-- One entry per level: look, weather, sounds and the objects you climb.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

return {
	{
		name = "Candle Cottage", icon = "🕯️", pattern = { "🕯️", "💗", "✨" }, sound = "crack", weather = "sparkles", music = "cozy",
		top = rgb(255, 196, 214), bottom = rgb(255, 236, 226), accent = rgb(255, 120, 160), wax = rgb(255, 246, 240), clock = 14, tint = rgb(255, 250, 250),
		objects = { "heart", "candles", "seal", "crayons", "starCandle", "tealight", "heart", "candles" },
	},
	{
		name = "Butter Breakfast", icon = "🧈", pattern = { "🧈", "🥞", "🍞" }, sound = "butter", weather = "sparkles", music = "cozy",
		top = rgb(255, 228, 140), bottom = rgb(255, 248, 214), accent = rgb(255, 190, 70), wax = rgb(255, 250, 236), clock = 9.5, tint = rgb(255, 252, 240),
		objects = { "butter", "pancakes", "toast", "friedEgg", "butter", "waffle", "pancakes", "toast" },
	},
	{
		name = "Spring Blossom", icon = "🌸", pattern = { "🌸", "🌷", "🦋" }, sound = "crack", weather = "petals", music = "sunny",
		top = rgb(190, 230, 190), bottom = rgb(255, 222, 236), accent = rgb(255, 150, 190), wax = rgb(255, 250, 252), clock = 11, tint = rgb(252, 255, 250),
		objects = { "flower", "ladybug", "bunny", "butterfly", "umbrella", "lilypad", "flower", "bunny" },
	},
	{
		name = "Squishy Friends", icon = "🐱", pattern = { "🐱", "🐻", "🐸" }, sound = "squish", weather = "hearts", music = "sunny",
		top = rgb(214, 204, 255), bottom = rgb(255, 226, 240), accent = rgb(180, 150, 255), wax = rgb(253, 250, 255), clock = 14, tint = rgb(252, 250, 255),
		objects = { "cat", "frog", "bear", "piggy", "chick", "cloud", "panda", "cat" },
	},
	{
		name = "Summer Splash", icon = "🍉", pattern = { "🍉", "🌴", "🐚" }, sound = "crack", weather = "bubbles", music = "sunny",
		top = rgb(130, 214, 240), bottom = rgb(255, 240, 200), accent = rgb(255, 130, 120), wax = rgb(250, 254, 255), clock = 13, tint = rgb(250, 254, 255),
		objects = { "watermelon", "popsicle", "beachBall", "orange", "shell", "floatie", "watermelon", "popsicle" },
	},
	{
		name = "Cozy Fabrics", icon = "🧶", pattern = { "🧶", "🧵", "🧸" }, sound = "fabric", weather = "sparkles", music = "cozy",
		top = rgb(214, 172, 160), bottom = rgb(246, 224, 206), accent = rgb(170, 60, 110), wax = rgb(255, 247, 238), clock = 15, tint = rgb(255, 248, 242),
		objects = { "leather", "button", "velvet", "suede", "yarn", "quilt", "leather", "velvet" },
	},
	{
		name = "Cake Bakery", icon = "🧁", pattern = { "🧁", "🍰", "🍩" }, sound = "cake", weather = "sprinkles", music = "sunny",
		top = rgb(255, 190, 210), bottom = rgb(255, 242, 220), accent = rgb(255, 130, 170), wax = rgb(255, 251, 245), clock = 14, tint = rgb(255, 252, 250),
		objects = { "layerCake", "donut", "macaron", "cookie", "chocolate", "cakeSlice", "donut", "macaron" },
	},
	{
		name = "Jelly and Soap Dream", icon = "🧼", pattern = { "🧼", "💜", "⭐" }, sound = "jelly", weather = "bubbles", music = "dreamy",
		top = rgb(176, 220, 255), bottom = rgb(226, 206, 255), accent = rgb(150, 140, 255), wax = rgb(250, 252, 255), clock = 15, tint = rgb(248, 250, 255),
		objects = { "jellyCube", "soapBar", "gummyBear", "galaxySoap", "jellyBean", "jellyStar", "bubbles", "soapBar" },
	},
	{
		name = "Spooky Cute Halloween", icon = "🎃", pattern = { "🎃", "👻", "🦇" }, sound = "crack", weather = "bats", music = "spooky",
		top = rgb(92, 62, 140), bottom = rgb(255, 150, 80), accent = rgb(255, 140, 40), wax = rgb(250, 244, 255), clock = 15.5, tint = rgb(255, 244, 252),
		objects = { "pumpkin", "ghost", "candyCorn", "bat", "cauldron", "blackCat", "wrappedCandy", "ghost" },
	},
	{
		name = "Thanksgiving Harvest", icon = "🦃", pattern = { "🦃", "🍁", "🥧" }, sound = "crack", weather = "leaves", music = "cozy",
		top = rgb(222, 140, 84), bottom = rgb(255, 224, 170), accent = rgb(205, 90, 40), wax = rgb(255, 248, 236), clock = 15, tint = rgb(255, 247, 236),
		objects = { "pumpkinPie", "leaf", "turkey", "corn", "acorn", "sunflower", "pumpkinPie", "leaf" },
	},
	{
		name = "Cozy Christmas", icon = "🎄", pattern = { "🎄", "❄️", "🎁" }, sound = "crack", weather = "snow", music = "christmas",
		top = rgb(44, 110, 84), bottom = rgb(190, 50, 62), accent = rgb(255, 214, 110), wax = rgb(250, 253, 255), clock = 14.5, tint = rgb(250, 252, 255),
		objects = { "gift", "gingerbread", "ornament", "snowman", "peppermint", "tree", "mitten", "bell" },
	},
	{
		name = "New Year's Eve", icon = "🎆", pattern = { "🎆", "🥳", "⭐" }, sound = "crack", weather = "confetti", music = "dreamy",
		top = rgb(28, 30, 84), bottom = rgb(110, 74, 170), accent = rgb(255, 214, 90), wax = rgb(252, 250, 255), clock = 18.4, tint = rgb(255, 250, 255),
		objects = { "partyClock", "balloon", "discoBall", "rocket", "yearSign", "goldStar", "balloon", "yearSign" },
	},
}
