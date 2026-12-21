//
//  ChaveiroTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

/// Usa o Chaveiro de verdade, com um serviço só do teste.
@Suite final class ChaveiroTests {
    private let chaveiro = Chaveiro(servico: "teste-\(UUID().uuidString)")
    
    deinit {
        try? chaveiro.apagar(.chaveDeSincronizacao)
        try? chaveiro.apagar(.acessoDropbox)
    }
    
    @Test func guardaSubstituiEApaga() throws {
        #expect(try chaveiro.ler(.chaveDeSincronizacao) == nil)
        
        try chaveiro.guardar(Data("um".utf8), em: .chaveDeSincronizacao)
        #expect(try chaveiro.ler(.chaveDeSincronizacao) == Data("um".utf8))
        
        try chaveiro.guardar(Data("dois".utf8), em: .chaveDeSincronizacao)
        #expect(try chaveiro.ler(.chaveDeSincronizacao) == Data("dois".utf8))
        
        try chaveiro.apagar(.chaveDeSincronizacao)
        try chaveiro.apagar(.chaveDeSincronizacao)          // de novo, sem erro
        #expect(try chaveiro.ler(.chaveDeSincronizacao) == nil)
    }
    
    @Test func cadaItemTemOSeuValor() throws {
        try chaveiro.guardar(Data("a".utf8), em: .chaveDeSincronizacao)
        try chaveiro.guardar(Data("b".utf8), em: .acessoDropbox)
        
        #expect(try chaveiro.ler(.chaveDeSincronizacao) == Data("a".utf8))
        #expect(try chaveiro.ler(.acessoDropbox) == Data("b".utf8))
    }
}
