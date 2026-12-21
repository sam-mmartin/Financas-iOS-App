//
//  NomeCategoria.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation

nonisolated enum NomeCategoria {
    static func chave(_ nome: String) -> String {
        nome.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: .caseInsensitive,
                     locale: Locale(identifier: "pt_BR"))
    }
}
