.pragma library

// Construct the Qt document from a small set of formatting tags. Every text
// node and link attribute passes through the same escaping boundary.
var formatting = ["b", "strong", "i", "em", "u", "s", "p", "div", "br", "ul", "ol", "li", "blockquote", "code", "pre", "a"]
var discardContents = ["script", "style", "iframe", "object", "svg", "math", "template", "head", "title"]

function decodeEntities(value) {
    var named = { amp:"&", lt:"<", gt:">", quot:'"', apos:"'", nbsp:"\u00a0", colon:":", newline:"\n", tab:"\t" }
    return value.replace(/&(#x[0-9a-f]{1,8}|#\d{1,10}|[a-z]+);/gi, function(entity, name) {
        if (name[0] !== "#")
            return Object.prototype.hasOwnProperty.call(named, name.toLowerCase()) ? named[name.toLowerCase()] : entity
        var point = name[1].toLowerCase() === "x" ? parseInt(name.slice(2), 16) : Number(name.slice(1))
        return point > 0 && point <= 0x10ffff && (point < 0xd800 || point > 0xdfff) ? String.fromCodePoint(point) : "\ufffd"
    })
}

function escape(value) {
    return value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;").replace(/'/g, "&#39;")
}

function httpsUrl(value) {
    // Explicit authority, no credentials, whitespace or ambiguous separators.
    if (typeof value !== "string" || value.length > 2048 || /[\s\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069<>"'\\]/.test(value))
        return ""
    return /^https:\/\/[a-z0-9.-]+(?::[0-9]{1,5})?(?:[/?#].*)?$/i.test(value) ? value : ""
}

function href(attributes) {
    var tokens = /([^\s=/'"<>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s<>"'`=]+)))?/g
    var attr
    while ((attr = tokens.exec(attributes)) !== null) {
        if (attr[1].toLowerCase() === "href")
            return httpsUrl(decodeEntities(attr[2] ?? attr[3] ?? attr[4] ?? ""))
    }
    return ""
}

function toRichText(input, linkColor) {
    var linkStyle = /^#[0-9a-f]{6}$/i.test(linkColor || "") ? ' style="color:' + linkColor + '"' : ""
    var source = String(input || "").slice(0, 20000)
    var tags = /<!--[\s\S]*?(?:-->|$)|<(\/?)([a-z][a-z0-9:-]*)((?:[^<>"']|"[^"]*"|'[^']*')*)>/gi
    var output = [], open = [], suppressed = [], offset = 0, match

    function appendText(text) {
        output.push(escape(decodeEntities(text)).replace(/\r\n?|\n/g, "<br>"))
    }

    while ((match = tags.exec(source)) !== null) {
        if (!suppressed.length) appendText(source.slice(offset, match.index))
        offset = tags.lastIndex
        if (!match[2]) continue
        var name = match[2].toLowerCase(), closing = match[1] === "/"
        if (suppressed.length || discardContents.includes(name)) {
            if (!closing && discardContents.includes(name)) suppressed.push(name)
            else if (closing && suppressed[suppressed.length - 1] === name) suppressed.pop()
            continue
        }
        if (!formatting.includes(name)) continue
        if (closing) {
            var index = open.lastIndexOf(name)
            if (index >= 0) while (open.length > index) output.push("</" + open.pop() + ">")
        } else if (name === "br") {
            output.push("<br>")
        } else if (open.length < 32) {
            var url = name === "a" ? href(match[3]) : ""
            if (name === "a" && (!url || open.includes("a"))) continue
            output.push(url ? '<a href="' + escape(url) + '"' + linkStyle + '>' : "<" + name + ">")
            open.push(name)
        }
    }
    if (!suppressed.length) appendText(source.slice(offset))
    while (open.length) output.push("</" + open.pop() + ">")
    return output.join("")
}
