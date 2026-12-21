//
//  FormatacaoTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct FormatacaoTests {
    @Test func reaisEhAMoedaBRL() {
        #expect(Decimal.FormatStyle.Currency.reais == .currency(code: "BRL"))
    }

    @Test func emPortuguesUsaVirgulaEPontoDeMilhar() {
        let texto = d("1234.5").formatted(.reais(locale: Locale(identifier: "pt_BR")))
        #expect(texto.hasPrefix("R$"))
        #expect(texto.contains("1.234,50"))
    }
}
