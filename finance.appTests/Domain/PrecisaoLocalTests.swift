//
//  PrecisaoLocalTests.swift
//  finance.app
//
//  Created by Samuel on 14/11/26.
//
import Testing
@testable import finance_app

@Suite struct PrecisaoLocalTests {
    @Test(arguments: [5.0, 65.0, 100.0])
    func ateCemMetrosESuficiente(metros: Double) {
        #expect(Local.precisaoSuficiente(metros))
    }
    
    @Test(arguments: [100.1, 500.0, 3_000.0])
    func acimaDeCemMetrosNaoServe(metros: Double) {
        #expect(!Local.precisaoSuficiente(metros))
    }
    
    /// O iOS usa precisão negativa para "posição inválida".
    @Test func precisaoNegativaNaoServe() {
        #expect(!Local.precisaoSuficiente(-1))
    }
}
