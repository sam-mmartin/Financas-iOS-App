//
//  ArquivoSincronizadoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ArquivoSincronizadoTests {
    let chave = ChaveDeSincronizacao()
    let copia = Backup(geradaEm: dia(2026, 12, 1),
                       despesas: [.init(id: UUID(), descricao: "Farmácia", valor: ValorSalvo(d("45.10")),
                                        data: dia(2026, 12, 5), formaPagamento: "pix")])
    
    @Test func idaEVolta() throws {
        let arquivo = try ArquivoSincronizado.cifrar(copia, com: chave)
        #expect(try ArquivoSincronizado.abrir(arquivo, com: chave) == copia)
    }
    
    @Test func osDadosNaoAparecemNoArquivo() throws {
        let arquivo = try ArquivoSincronizado.cifrar(copia, com: chave)
        
        #expect(arquivo.range(of: Data("Farmácia".utf8)) == nil)
        #expect(arquivo.range(of: Data("45.1".utf8)) == nil)
    }
    
    @Test func outroCodigoNaoAbre() throws {
        let arquivo = try ArquivoSincronizado.cifrar(copia, com: chave)
        
        #expect(throws: ArquivoSincronizado.Erro.codigoErrado) {
            try ArquivoSincronizado.abrir(arquivo, com: ChaveDeSincronizacao())
        }
    }
    
    @Test func arquivoAlteradoOuCortadoNaoAbre() throws {
        let arquivo = try ArquivoSincronizado.cifrar(copia, com: chave)
        var alterado = arquivo
        alterado[alterado.count - 20] ^= 1
        
        for estragado in [alterado, Data(arquivo.dropLast(10)), Data(arquivo.prefix(12))] {
            #expect(throws: ArquivoSincronizado.Erro.codigoErrado) {
                try ArquivoSincronizado.abrir(estragado, com: chave)
            }
        }
    }
    
    @Test func arquivoDeOutroTipoEhRecusado() {
        for outro in [Data(), Data("{}".utf8), Data("um texto qualquer".utf8)] {
            #expect(throws: ArquivoSincronizado.Erro.naoEhDoApp) {
                try ArquivoSincronizado.abrir(outro, com: chave)
            }
        }
    }
    
    @Test func versaoMaisNovaEhRecusada() throws {
        var arquivo = try ArquivoSincronizado.cifrar(copia, com: chave)
        arquivo[7] = 2
        
        #expect(throws: ArquivoSincronizado.Erro.versaoMaisNova) {
            try ArquivoSincronizado.abrir(arquivo, com: chave)
        }
    }
}
