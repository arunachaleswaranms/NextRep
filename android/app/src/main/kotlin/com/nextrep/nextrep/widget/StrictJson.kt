package com.nextrep.nextrep.widget

/**
 * A strict reader for the widget snapshot's JSON (ANDROID_WIDGET_SPEC § 5.2).
 *
 * The snapshot is a small, fixed contract written by NextRep's own Dart
 * code, so this accepts only what that contract needs and refuses the
 * rest: objects (no duplicate keys), arrays, strings, `true`, `false`,
 * `null` and **integers** (no fractions or exponents). Nesting is limited
 * to [MAX_DEPTH]. Anything else, including trailing data, throws
 * [Malformed]; the caller then treats the snapshot as unavailable.
 *
 * Plain Kotlin on purpose: `org.json` is only a stub in JVM unit tests,
 * and the widget adds no dependency.
 */
internal object StrictJson {
    const val MAX_DEPTH = 6

    class Malformed(message: String) : Exception(message)

    /**
     * Writes a value of the shapes [parse] returns (13E3: the coordinator
     * sets the render token on a parsed snapshot and writes it back). Keys
     * keep their order; strings are escaped as JSON requires. Anything
     * else throws [IllegalArgumentException].
     */
    fun write(value: Any?): String = StringBuilder().also { write(value, it) }.toString()

    private fun write(value: Any?, out: StringBuilder) {
        when (value) {
            null -> out.append("null")
            is Boolean -> out.append(value)
            is Long -> out.append(value)
            is Int -> out.append(value)
            is String -> {
                out.append('"')
                for (c in value) {
                    when {
                        c == '"' -> out.append("\\\"")
                        c == '\\' -> out.append("\\\\")
                        c == '\n' -> out.append("\\n")
                        c == '\r' -> out.append("\\r")
                        c == '\t' -> out.append("\\t")
                        c < ' ' -> out.append("\\u%04x".format(c.code))
                        else -> out.append(c)
                    }
                }
                out.append('"')
            }
            is List<*> -> {
                out.append('[')
                value.forEachIndexed { i, item ->
                    if (i > 0) out.append(',')
                    write(item, out)
                }
                out.append(']')
            }
            is Map<*, *> -> {
                out.append('{')
                var first = true
                for ((k, v) in value) {
                    require(k is String) { "object keys are strings" }
                    if (!first) out.append(',')
                    first = false
                    write(k, out)
                    out.append(':')
                    write(v, out)
                }
                out.append('}')
            }
            else -> throw IllegalArgumentException("not a JSON value: ${value.javaClass.simpleName}")
        }
    }

    /** Objects are `Map<String, Any?>` (key order kept), arrays `List<Any?>`, integers `Long`. */
    fun parse(text: String): Any? {
        val reader = Reader(text)
        reader.skipWhitespace()
        val value = reader.value(0)
        reader.skipWhitespace()
        if (!reader.atEnd()) throw Malformed("trailing data at ${reader.pos}")
        return value
    }

    private class Reader(private val text: String) {
        var pos = 0

        fun atEnd() = pos >= text.length

        fun skipWhitespace() {
            while (pos < text.length && text[pos] in " \t\r\n") pos++
        }

        private fun peek(): Char =
            if (pos < text.length) text[pos] else throw Malformed("unexpected end")

        private fun expect(c: Char) {
            if (peek() != c) throw Malformed("expected '$c' at $pos")
            pos++
        }

        fun value(depth: Int): Any? {
            if (depth > MAX_DEPTH) throw Malformed("nested too deeply")
            return when (val c = peek()) {
                '{' -> obj(depth)
                '[' -> array(depth)
                '"' -> string()
                't' -> literal("true", true)
                'f' -> literal("false", false)
                'n' -> literal("null", null)
                else -> if (c == '-' || c in '0'..'9') integer() else throw Malformed("unexpected '$c' at $pos")
            }
        }

        private fun literal(word: String, result: Any?): Any? {
            if (!text.startsWith(word, pos)) throw Malformed("bad literal at $pos")
            pos += word.length
            return result
        }

        private fun integer(): Long {
            val start = pos
            if (peek() == '-') pos++
            if (atEnd() || text[pos] !in '0'..'9') throw Malformed("bad number at $start")
            if (text[pos] == '0' && pos + 1 < text.length && text[pos + 1] in '0'..'9') {
                throw Malformed("leading zero at $start")
            }
            while (pos < text.length && text[pos] in '0'..'9') pos++
            if (pos < text.length && text[pos] in ".eE") throw Malformed("not an integer at $start")
            val digits = text.substring(start, pos)
            if (digits.length > 16) throw Malformed("number too large at $start")
            return digits.toLong()
        }

        private fun string(): String {
            expect('"')
            val out = StringBuilder()
            while (true) {
                val c = peek()
                pos++
                when {
                    c == '"' -> return out.toString()
                    c == '\\' -> {
                        when (val e = peek().also { pos++ }) {
                            '"', '\\', '/' -> out.append(e)
                            'b' -> out.append('\b')
                            'f' -> out.append('\u000C')
                            'n' -> out.append('\n')
                            'r' -> out.append('\r')
                            't' -> out.append('\t')
                            'u' -> {
                                if (pos + 4 > text.length) throw Malformed("bad escape")
                                val hex = text.substring(pos, pos + 4)
                                val code = hex.toIntOrNull(16) ?: throw Malformed("bad escape")
                                out.append(code.toChar())
                                pos += 4
                            }
                            else -> throw Malformed("bad escape '$e'")
                        }
                    }
                    c < ' ' -> throw Malformed("control character in string")
                    else -> out.append(c)
                }
            }
        }

        private fun array(depth: Int): List<Any?> {
            expect('[')
            val items = ArrayList<Any?>()
            skipWhitespace()
            if (peek() == ']') {
                pos++
                return items
            }
            while (true) {
                skipWhitespace()
                items.add(value(depth + 1))
                skipWhitespace()
                when (peek()) {
                    ',' -> pos++
                    ']' -> {
                        pos++
                        return items
                    }
                    else -> throw Malformed("expected ',' or ']' at $pos")
                }
            }
        }

        private fun obj(depth: Int): Map<String, Any?> {
            expect('{')
            val map = LinkedHashMap<String, Any?>()
            skipWhitespace()
            if (peek() == '}') {
                pos++
                return map
            }
            while (true) {
                skipWhitespace()
                val key = string()
                if (map.containsKey(key)) throw Malformed("duplicate key '$key'")
                skipWhitespace()
                expect(':')
                skipWhitespace()
                map[key] = value(depth + 1)
                skipWhitespace()
                when (peek()) {
                    ',' -> pos++
                    '}' -> {
                        pos++
                        return map
                    }
                    else -> throw Malformed("expected ',' or '}' at $pos")
                }
            }
        }
    }
}
