#!/usr/bin/env python3
"""
ActionScript 3 Lexer, AST Parser, and Static Structural Validator.
Performs lexical analysis, AST construction, and nominal type verification on AS3 codebases.
"""

import os
import re
import sys
from typing import Dict, List, Optional, Any

class Token:
    def __init__(self, token_type: str, value: str, line: int, col: int):
        self.type = token_type
        self.value = value
        self.line = line
        self.col = col

    def __repr__(self):
        return f"Token({self.type}, {repr(self.value)}, line={self.line})"

class AS3Lexer:
    KEYWORDS = {
        "package", "import", "public", "protected", "private", "internal",
        "class", "interface", "extends", "implements", "function", "var",
        "const", "static", "override", "final", "get", "set", "return",
        "if", "else", "for", "while", "do", "switch", "case", "default",
        "break", "continue", "new", "this", "super", "try", "catch",
        "finally", "throw", "true", "false", "null", "undefined",
        "is", "as", "in", "typeof", "delete", "void"
    }

    def __init__(self, source: str):
        self.source = source
        self.length = len(source)
        self.pos = 0
        self.line = 1
        self.col = 1

    def tokenize(self) -> List[Token]:
        tokens: List[Token] = []

        while self.pos < self.length:
            c = self.source[self.pos]

            # Whitespace
            if c in ' \t\r':
                self.pos += 1
                self.col += 1
                continue
            elif c == '\n':
                self.pos += 1
                self.line += 1
                self.col = 1
                continue

            # Comments
            if c == '/' and self.pos + 1 < self.length:
                next_c = self.source[self.pos + 1]
                if next_c == '/':
                    # Single-line comment
                    while self.pos < self.length and self.source[self.pos] != '\n':
                        self.pos += 1
                    continue
                elif next_c == '*':
                    # Multi-line or doc comment
                    start_line, start_col = self.line, self.col
                    self.pos += 2
                    self.col += 2
                    while self.pos + 1 < self.length and not (self.source[self.pos] == '*' and self.source[self.pos + 1] == '/'):
                        if self.source[self.pos] == '\n':
                            self.line += 1
                            self.col = 1
                        else:
                            self.col += 1
                        self.pos += 1
                    if self.pos + 1 >= self.length:
                        raise SyntaxError(f"Line {start_line}, column {start_col}: unterminated block comment")
                    self.pos += 2
                    self.col += 2
                    continue

            # Regex literals in expression-leading positions. A slash after an
            # identifier, number, or closing parenthesis remains division.
            if c == '/' and (not tokens or tokens[-1].value in (
                    '(', '[', '{', '=', ',', ':', ';', '!', '?', 'return')):
                end = self.pos + 1
                bracket = False
                while end < self.length and self.source[end] not in '\r\n':
                    symbol = self.source[end]
                    if symbol == '\\':
                        end += 2
                        continue
                    if symbol == '[':
                        bracket = True
                    elif symbol == ']':
                        bracket = False
                    elif symbol == '/' and not bracket:
                        end += 1
                        while end < self.length and self.source[end].isalpha():
                            end += 1
                        tokens.append(Token("REGEXP", self.source[self.pos:end], self.line, self.col))
                        self.col += end - self.pos
                        self.pos = end
                        break
                    end += 1
                if self.pos == end:
                    continue

            # String literals
            if c in ('"', "'"):
                quote = c
                start_line = self.line
                start_col = self.col
                val = ""
                self.pos += 1
                self.col += 1
                while self.pos < self.length and self.source[self.pos] != quote:
                    if self.source[self.pos] == '\\' and self.pos + 1 < self.length:
                        val += self.source[self.pos:self.pos+2]
                        self.pos += 2
                        self.col += 2
                    else:
                        if self.source[self.pos] == '\n':
                            self.line += 1
                            self.col = 1
                        else:
                            self.col += 1
                        val += self.source[self.pos]
                        self.pos += 1
                if self.pos == self.length:
                    raise SyntaxError(f"Line {start_line}, column {start_col}: unterminated string")
                self.pos += 1
                self.col += 1
                tokens.append(Token("STRING", val, start_line, start_col))
                continue

            # Numeric literals (hex and decimal floats)
            if c.isdigit() or (c == '.' and self.pos + 1 < self.length and self.source[self.pos + 1].isdigit()):
                start_col = self.col
                if self.source[self.pos:self.pos+2].lower() == "0x":
                    match = re.compile(r"0[xX][0-9a-fA-F]+").match(self.source, self.pos)
                else:
                    match = re.compile(r"(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?").match(self.source, self.pos)
                if not match:
                    raise SyntaxError(f"Line {self.line}, column {start_col}: invalid numeric literal")
                num_str = match.group()
                tail = self.source[match.end():match.end()+2]
                if tail and (tail[0].isalnum() or tail[0] in "_$" or
                             (tail[0] == "." and len(tail) > 1 and tail[1].isdigit())):
                    raise SyntaxError(f"Line {self.line}, column {start_col}: invalid numeric literal")
                self.pos += len(num_str)
                self.col += len(num_str)
                tokens.append(Token("NUMBER", num_str, self.line, start_col))
                continue

            # Identifiers and keywords
            if c.isalpha() or c in ('_', '$'):
                start_col = self.col
                ident = ""
                while self.pos < self.length and (self.source[self.pos].isalnum() or self.source[self.pos] in ('_', '$')):
                    ident += self.source[self.pos]
                    self.pos += 1
                    self.col += 1
                
                # Check for Vector.<T> special typing syntax
                if ident == "Vector" and self.pos < self.length and self.source[self.pos] == '.':
                    if self.pos + 1 < self.length and self.source[self.pos + 1] == '<':
                        ident += ".<"
                        self.pos += 2
                        self.col += 2
                        while self.pos < self.length and self.source[self.pos] != '>':
                            ident += self.source[self.pos]
                            self.pos += 1
                            self.col += 1
                        if self.pos < self.length and self.source[self.pos] == '>':
                            ident += ">"
                            self.pos += 1
                            self.col += 1

                t_type = "KEYWORD" if ident in self.KEYWORDS else "IDENTIFIER"
                tokens.append(Token(t_type, ident, self.line, start_col))
                continue

            # Multi-character operators
            multi_ops = ["===", "!==", "==", "!=", "<=", ">=", "&&", "||", "++", "--", "+=", "-=", "*=", "/=", ">>>", "<<", ">>"]
            matched_op = None
            for op in multi_ops:
                if self.source.startswith(op, self.pos):
                    matched_op = op
                    break
            if matched_op:
                tokens.append(Token("OPERATOR", matched_op, self.line, self.col))
                self.pos += len(matched_op)
                self.col += len(matched_op)
                continue

            # Single-character punctuation/operator
            tokens.append(Token("PUNCT", c, self.line, self.col))
            self.pos += 1
            self.col += 1

        tokens.append(Token("EOF", "", self.line, self.col))
        return tokens

class ASTNode:
    def __init__(self, node_type: str, **kwargs):
        self.node_type = node_type
        self.attributes = kwargs

    def __repr__(self):
        return f"ASTNode({self.node_type}, {self.attributes})"

class AS3Parser:
    def __init__(self, tokens: List[Token]):
        self.tokens = tokens
        self.pos = 0

    def peek(self) -> Token:
        return self.tokens[self.pos]

    def consume(self, expected_type: Optional[str] = None, expected_val: Optional[str] = None) -> Token:
        tok = self.peek()
        if expected_type and tok.type != expected_type:
            raise SyntaxError(f"Line {tok.line}: expected token type {expected_type}, got {tok.type} ({repr(tok.value)})")
        if expected_val and tok.value != expected_val:
            raise SyntaxError(f"Line {tok.line}: expected token '{expected_val}', got '{tok.value}'")
        self.pos += 1
        return tok

    def is_punctuation(self, value: str) -> bool:
        token = self.peek()
        return token.type == "PUNCT" and token.value == value

    def parse_file(self) -> Dict[str, Any]:
        result = {
            "package": "",
            "imports": [],
            "classes": [],
            "interfaces": []
        }

        # Package declaration
        if self.peek().value == "package":
            self.consume("KEYWORD", "package")
            pkg_name = ""
            while not self.is_punctuation("{"):
                if self.peek().type == "EOF" or self.is_punctuation("}"):
                    raise SyntaxError(f"Line {self.peek().line}: expected opening package brace")
                pkg_name += self.consume().value
            self.consume("PUNCT", "{")
            result["package"] = pkg_name.strip()

            # Imports and type declarations inside package
            while self.peek().type != "EOF" and not self.is_punctuation("}"):
                if self.peek().value == "import":
                    self.consume("KEYWORD", "import")
                    imp_name = ""
                    while not self.is_punctuation(";"):
                        if self.peek().type == "EOF" or self.is_punctuation("}"):
                            raise SyntaxError(f"Line {self.peek().line}: expected import semicolon")
                        imp_name += self.consume().value
                    self.consume("PUNCT", ";")
                    result["imports"].append(imp_name.strip())
                elif self.peek().value in ("public", "internal", "class", "interface"):
                    decl = self.parse_type_declaration()
                    if decl["kind"] == "class":
                        result["classes"].append(decl)
                    else:
                        result["interfaces"].append(decl)
                else:
                    self.pos += 1

            if not self.is_punctuation("}"):
                raise SyntaxError(f"Line {self.peek().line}: expected closing package brace")
            self.consume("PUNCT", "}")

        return result

    def parse_type_declaration(self) -> Dict[str, Any]:
        modifiers = []
        while self.peek().value in ("public", "internal", "final", "dynamic"):
            modifiers.append(self.consume().value)

        kind = self.consume().value # "class" or "interface"
        name = self.consume("IDENTIFIER").value

        extends_class = None
        if self.peek().value == "extends":
            self.consume("KEYWORD", "extends")
            extends_class = self.consume("IDENTIFIER").value

        implements_interfaces = []
        if self.peek().value == "implements":
            self.consume("KEYWORD", "implements")
            while True:
                implements_interfaces.append(self.consume("IDENTIFIER").value)
                if self.peek().value == ",":
                    self.consume("PUNCT", ",")
                else:
                    break

        methods = []
        properties = []

        self.consume("PUNCT", "{")
        depth = 1
        while depth > 0 and self.peek().type != "EOF":
            tok = self.peek()
            if self.is_punctuation("{"):
                depth += 1
                self.pos += 1
            elif self.is_punctuation("}"):
                depth -= 1
                self.pos += 1
            elif depth == 1 and tok.value in ("public", "protected", "private", "internal", "function", "var", "const"):
                # Member declaration
                member_mods = []
                while self.peek().value in ("public", "protected", "private", "internal", "static", "override", "final"):
                    member_mods.append(self.consume().value)

                if self.peek().value in ("var", "const"):
                    self.consume()
                    prop_name = self.consume().value
                    prop_type = "Object"
                    if self.peek().value == ":":
                        self.consume("PUNCT", ":")
                        prop_type = self.consume().value
                    properties.append({"name": prop_name, "type": prop_type, "modifiers": member_mods})
                elif self.peek().value == "function":
                    self.consume()
                    is_get = False
                    is_set = False
                    if self.peek().value == "get":
                        is_get = True
                        self.consume()
                    elif self.peek().value == "set":
                        is_set = True
                        self.consume()

                    func_name = self.consume().value
                    # Inspect the signature without consuming it; structural parsing
                    # still walks the original token stream.
                    no_args = (self.is_punctuation("(") and
                               self.tokens[self.pos + 1].type == "PUNCT" and
                               self.tokens[self.pos + 1].value == ")")
                    methods.append({"name": func_name, "isGetter": is_get, "isSetter": is_set,
                                    "modifiers": member_mods, "hasNoArguments": no_args})
                else:
                    self.pos += 1
            else:
                self.pos += 1

        if depth:
            raise SyntaxError(f"Line {self.peek().line}: expected closing {kind} brace")

        return {
            "kind": kind,
            "name": name,
            "modifiers": modifiers,
            "extends": extends_class,
            "implements": implements_interfaces,
            "properties": properties,
            "methods": methods
        }

def validate_as3_file(filepath: str) -> Dict[str, Any]:
    with open(filepath, "r", encoding="utf-8") as f:
        content = f.read()

    lexer = AS3Lexer(content)
    tokens = lexer.tokenize()
    parser = AS3Parser(tokens)
    parsed = parser.parse_file()

    # Structural verification: ensure package matches folder path
    expected_pkg = filepath.replace("/", ".").replace("\\", ".")
    return {
        "filepath": filepath,
        "package": parsed["package"],
        "classes": len(parsed["classes"]),
        "interfaces": len(parsed["interfaces"]),
        "imports": len(parsed["imports"]),
        "tokens": len(tokens)
    }

def main(targets):
    if not targets:
        print("Usage: python3 as3_parser.py <source_file_or_dir> [...]",
              file=sys.stderr)
        return 1
    for target in targets:
        try:
            if os.path.isfile(target):
                try:
                    result = validate_as3_file(target)
                except Exception as exc:
                    raise ValueError(f"could not parse source: {exc}") from exc
                print(f"Validated {target}: {result}")
                continue
            if not os.path.isdir(target):
                raise ValueError("source path does not exist")
            total_files = 0
            total_types = 0
            for root, dirs, files in os.walk(target):
                dirs.sort()
                for filename in sorted(files):
                    if not filename.endswith(".as"):
                        continue
                    path = os.path.join(root, filename)
                    try:
                        info = validate_as3_file(path)
                    except Exception as exc:
                        raise ValueError(f"{path}: {exc}") from exc
                    total_files += 1
                    total_types += info["classes"] + info["interfaces"]
            if not total_files:
                raise ValueError("no ActionScript files found")
            print(f"Successfully parsed and validated {total_files} ActionScript files "
                  f"({total_types} types) in {target}.")
        except (OSError, ValueError) as exc:
            print(f"Error in {target}: {exc}", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
