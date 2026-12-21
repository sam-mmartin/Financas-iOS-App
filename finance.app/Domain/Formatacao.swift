//
//  Formatacao.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import Foundation

nonisolated extension FormatStyle where Self == Decimal.FormatStyle.Currency {
    static var reais: Self {
        .currency(code: "BRL")
    }
    
    static func reais(locale: Locale) -> Self {
        .currency(code: "BRL").locale(locale)
    }
}
