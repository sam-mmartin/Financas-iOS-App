//
//  ChaveDeSincronizacaoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ChaveDeSincronizacaoTests {
    @Test func codigoVoltaNaMesmaChave() throws {
        for _ in 1...200 {
            let chave = ChaveDeSincronizacao()
            #expect(ChaveDeSincronizacao(codigo: chave.codigo) == chave)
        }
    }
    
    @Test func codigoTemSeteGruposDeQuatro() {
        let grupos = ChaveDeSincronizacao().codigo.split(separator: "-")
        
        #expect(grupos.count == 7)
        #expect(grupos.allSatisfy { $0.count == 4 })
    }
    
    /// O valor é fixo de propósito: mudar a conta deixaria os códigos antigos sem valor.
    @Test func codigoNaoMudaEntreVersoesDoApp() throws {
        let chave = try #require(ChaveDeSincronizacao(segredo: Data(0..<16)))
        #expect(chave.codigo == "000G-40R4-0M30-E209-185G-R38E-1WY5")
    }
    
    @Test func aceitaMinusculasEspacosELetrasParecidas() throws {
        let chave = try #require(ChaveDeSincronizacao(segredo: Data(0..<16)))
        let digitado = " " + chave.codigo.lowercased()
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "0", with: "o")
            .replacingOccurrences(of: "1", with: "l")
        
        #expect(ChaveDeSincronizacao(codigo: digitado) == chave)
    }
    
    @Test func recusaErroDeDigitacao() {
        let codigo = ChaveDeSincronizacao().codigo
        let trocado = (codigo.first == "A" ? "B" : "A") + codigo.dropFirst()
        
        #expect(ChaveDeSincronizacao(codigo: trocado) == nil)
        #expect(ChaveDeSincronizacao(codigo: String(codigo.dropLast())) == nil)
        #expect(ChaveDeSincronizacao(codigo: codigo + "7") == nil)
        #expect(ChaveDeSincronizacao(codigo: "") == nil)
    }
}
