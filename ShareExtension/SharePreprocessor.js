var SharePreprocessor = function() {};

SharePreprocessor.prototype = {
    run: function(arguments) {
        arguments.completionFunction({
            title: document.title || "",
            url: window.location.href || "",
            body: readableText(document, 3000)
        });
    }
};

function readableText(documentRef, maxLength) {
    var article = documentRef.querySelector("article");
    var main = documentRef.querySelector("main");
    var source = article || main || documentRef.body;
    var pieces = [];
    var nodes;

    if (!source) {
        return "";
    }

    nodes = source.querySelectorAll("h1, h2, h3, p, li, blockquote");
    for (var index = 0; index < nodes.length; index += 1) {
        pushCleanText(pieces, nodes[index].textContent, maxLength);
        if (pieces.join("\n\n").length >= maxLength) {
            break;
        }
    }

    if (pieces.length === 0) {
        pushCleanText(pieces, source.textContent, maxLength);
    }

    return pieces.join("\n\n").slice(0, maxLength);
}

function pushCleanText(pieces, value, maxLength) {
    var cleaned = (value || "")
        .replace(/\s+/g, " ")
        .trim();
    var currentLength = pieces.join("\n\n").length;
    var remaining = maxLength - currentLength;

    if (!cleaned || cleaned.length < 12 || remaining <= 0) {
        return;
    }

    pieces.push(cleaned.slice(0, remaining));
}
