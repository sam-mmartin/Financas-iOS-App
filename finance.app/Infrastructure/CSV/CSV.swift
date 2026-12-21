//
//  CSV.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

nonisolated enum CSV {
    /// Cabeçalho e linhas já em texto: é o que sai do MainActor para virar CSV fora dele.
    nonisolated struct Tabela: Equatable, Sendable {
        let cabecalho: [String]
        let linhas: [[String]]
    }
    
    /// Caracteres que obrigam o campo a ir entre aspas (RFC 4180).
    private static let especiais: Set<Unicode.Scalar> = [",", "\"", "\n", "\r"]
    
    /// Caracteres que fazem o Excel e o Numbers tratarem a célula como fórmula.
    private static let inicioDeFormula: Set<Character> = ["=", "+", "-", "@", "\t", "\r"]
    
    static func gerar(_ tabela: Tabela) -> String {
        gerar(cabecalho: tabela.cabecalho, linhas: tabela.linhas)
    }
    
    static func gerar(cabecalho: [String], linhas: some Sequence<[String]>) -> String {
        var texto = linha(cabecalho)
        
        for campos in linhas {
            texto += linha(campos)
        }
        
        return texto
    }
    
    static func campo(_ valor: String) -> String {
        guard valor.unicodeScalars.contains(where: especiais.contains) else {
            return valor
        }
        
        return "\"" + valor.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
    
    /// Texto livre (descrição, categoria, local) protegido contra virar fórmula ao
    /// abrir na planilha: um apóstrofo na frente. Só para texto: números e datas
    /// saem como estão, porque uma latitude também começa com "-".
    static func texto(_ valor: String) -> String {
        pareceFormula(valor) ? "'" + valor : valor
    }
    
    /// Começa com um caractere de fórmula, ou com apóstrofos seguidos de um. O
    /// segundo caso ganha mais um apóstrofo, para a importação sempre tirar
    /// exatamente um e devolver o texto original.
    static func pareceFormula(_ valor: String) -> Bool {
        guard let primeiro = valor.first else {
            return false
        }
        
        if inicioDeFormula.contains(primeiro) {
            return true
        }
        
        return primeiro == "'" && pareceFormula(String(valor.dropFirst()))
    }
    
    /// O inverso de `texto(_:)`: tira o apóstrofo que a exportação pôs. Um apóstrofo
    /// que não está protegendo nada (como em "'abc") fica.
    static func semProtecao(_ valor: String) -> String {
        guard valor.first == "'", pareceFormula(String(valor.dropFirst())) else {
            return valor
        }
        
        return String(valor.dropFirst())
    }
    
    static func valor(_ valor: Decimal) -> String {
        "\(valor)"
    }
    
    static func data(_ data: Date, fuso: TimeZone) -> String {
        data.formatted(Date.ISO8601FormatStyle(timeZone: fuso).year().month().day())
    }
    
    private static func linha(_ campos: [String]) -> String {
        campos.map(campo).joined(separator: ",") + "\r\n"
    }
}
