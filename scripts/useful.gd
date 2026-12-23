class_name Useful
extends RefCounted
## What is worth an animal's time on the web. Whoever wants to find something out has no use for shops, for pages that want an
## account first, and for the ones that only collect clicks. This is only for the two of them: you can go wherever you like.

const SHOPS := "(?i)(?:^|\\.)(?:amazon|ebay|etsy|walmart|aliexpress|alibaba|temu|shein|wish|target|bestbuy|homedepot|lowes|wayfair|costco|kohls|macys|overstock|newegg|chewy|petco|petsmart|zazzle|redbubble|teepublic|society6|cafepress|spreadshirt|teespring|michaels|joann|hobbylobby|argos|currys|johnlewis|flipkart|myntra|rakuten|mercari|poshmark|depop|gumtree|craigslist|dhgate|banggood|made-in-china|wholesalecentral|uline|grainger|zappos|asos|nordstrom|sephora|ulta|gamestop|sweetwater|guitarcenter|reverb|thomann|idealo|pricerunner|shopping|bol|allegro|mercadolibre|shopee|lazada|jd|taobao|tmall|stockx|goat|1stdibs|chairish|shutterstock|istockphoto|gettyimages|alamy|dreamstime|123rf|depositphotos|adobestock|cgtrader|turbosquid|groupon|retailmenot|slickdeals)\\.(?:[a-z]{2,3})(?:\\.[a-z]{2})?$|^(?:shop|store|buy|cart|checkout|deals|coupons?|order)\\.|\\.(?:shop|store|shopping|deals|buy|coupons|sale)$"
const ASKS_WHO := "(?i)(?:^|\\.)(?:facebook|instagram|linkedin|tiktok|x|twitter|threads|snapchat|messenger|whatsapp|quora|scribd|chegg|coursehero|studocu|researchgate|academia|glassdoor|indeed|tripadvisor|yelp|booking|expedia|airbnb|hotels|kayak|ticketmaster|stubhub|zillow|realtor|crunchbase)\\.(?:com|net|org|edu|co\\.uk)$"
const SELLS_THERE := "(?i)/(?:products?|shop|store|buy|cart|basket|checkout|dp|gp/product|itm|listing|sale|deals?|coupons?|pricing|order|affiliate|p/[a-z0-9-]*\\d{5,}|collections/[^/]+/products)(?:[/?#.]|$)"
const SELLS := "(?i)[$€£¥]\\s?\\d|\\d\\s?(?:usd|eur|gbp|dollars)\\b|\\b(?:for sale|free shipping|fast shipping|free delivery|best prices?|lowest price|low prices|on sale|in stock|add to (?:cart|basket|bag)|buy (?:online|now|it|cheap|the best|\\w+ online)|shop (?:for|online|now|our|the|all)|online (?:shop|store)|official (?:store|shop)|wholesale|discounts?|coupons?|promo codes?|deals on|price comparison|suppliers?|manufacturers?|bulk order|gift ideas|stock photos?|royalty.free|vector (?:art|images?)|near me|book (?:now|online|a)|rent (?:a|an)|hire (?:a|an)|get a quote|top \\d+ best|\\d+ best .{0,40}(?:20\\d\\d|to buy|reviews?)|best .{0,40}(?:of 20\\d\\d|to buy|reviews?))\\b"
## What words on a link promise, for what one wants to know. No place is on this list: only how they are put.
const PROMISES := {
	"know": "(?i)what (?:is|are)|encyclop|\\bfacts?\\b|history|explained|definition|museum|wiki|guide to|introduction|about|origin|how .{0,30}works?|science|learn",
	"how": "(?i)\\bhow (?:to|do|does|is|are)|beginner|step.by.step|\\bsteps?\\b|tutorial|guide|basics|for (?:kids|beginners|dummies)|learn|instructions?|techniques?|lesson|rules|recipe|make your own|\\bdiy\\b|tips",
	"look": "(?i)pictures?|photos?|gallery|images?|looks? like|identif|drawing|design|architecture|art\\b",
}


## Is this somebody who wants to sell something, or who wants to know who's there first?
static func is_waste(address: String, words := "") -> bool:
	var host := Page.host_of(address)
	if Surfing._word_in(SHOPS, host) or Surfing._word_in(ASKS_WHO, host):
		return true
	var path := address.get_slice("://", 1)
	path = path.substr(path.find("/")) if path.contains("/") else ""
	return (not path.begins_with("/wiki/") and Surfing._word_in(SELLS_THERE, path.get_slice("?", 0) + "/")) or Surfing._word_in(SELLS, words)


## It's there now, and all of it is a shop window.
static func is_shop(page: Page) -> bool:
	if Web.is_search(page.host()):
		return false
	if Surfing._word_in(SHOPS, page.host()):
		return true
	var basket := 0
	var prices := 0
	for t in page.things:
		basket += int(Surfing._word_in("(?i)^(?:add to (?:cart|basket|bag)|buy (?:it )?now|(?:view |my )?(?:cart|basket|bag)(?: \\(?\\d+\\)?)?|checkout|choose options|quick (?:shop|view|buy))$", t.words.strip_edges()))
	for t in page.text:
		prices += int(t.words.length() < 60 and Surfing._word_in("[$€£¥]\\s?\\d|\\d\\s?[€£]", t.words))
	return basket >= 3 or (basket >= 1 and prices >= 2) or prices >= 8


## How much a link in a list of what was found promises for this, 0 to 1. step: "know", "how" or "look".
static func promise(t: Dictionary, asked: String, step: String) -> float:
	if is_waste(t.to, t.words):
		return 0.0
	var out := 0.35
	var words := Array(asked.to_lower().split(" ", false)).filter(func(w: String) -> bool: return w.length() > 3 and not w in ["what", "with", "beginners", "make", "made", "used"])
	if not words.is_empty():
		var has := words.filter(func(w: String) -> bool: return t.words.containsn(w)).size()
		out += 0.4 * has / words.size() - 0.25 * float(has == 0)
	if PROMISES.has(step) and Surfing._word_in(PROMISES[step], t.words):
		out += 0.25
	return clampf(out, 0.05, 1.0)
