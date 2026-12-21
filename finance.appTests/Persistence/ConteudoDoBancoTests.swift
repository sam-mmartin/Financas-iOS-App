//
//  ConteudoDoBancoTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ConteudoDoBancoTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func bancoNovoAceitaImportacaoENaoTemOQueExportar() throws {
        let conteudo = try ConteudoDoBanco.ler(contexto)
        
        #expect(conteudo.aceitaImportacao)
        #expect(!conteudo.temOQueGuardarNoBackup)
        #expect(!conteudo.temOQueGuardarNasPlanilhas)
    }
    
    /// Antes, a tela desabilitava o backup aqui.
    @Test func soCategoriasAceitaImportacaoEJaTemBackup() throws {
        contexto.insert(Categoria(nome: "Mercado"))
        try contexto.save()
        
        let conteudo = try ConteudoDoBanco.ler(contexto)
        
        #expect(conteudo.aceitaImportacao)
        #expect(conteudo.temOQueGuardarNoBackup)
        #expect(!conteudo.temOQueGuardarNasPlanilhas)
    }
    
    /// Antes, o CSV importava aqui.
    @Test func recorrenciaSemLancamentosBloqueiaAsDuasImportacoes() throws {
        contexto.insert(Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                    diaDoMes: 5, inicio: dia(2027, 1, 5)))
        try contexto.save()
        
        #expect(!(try ConteudoDoBanco.ler(contexto).aceitaImportacao))
        #expect(throws: Importacao.Erro.bancoNaoVazio) {
            try Importacao.gravar(Importacao.Lote(), em: contexto)
        }
        #expect(throws: Backup.Erro.bancoNaoVazio) {
            try Backup(geradaEm: dia(2026, 11, 11)).gravar(em: contexto)
        }
    }
    
    @Test func soContasAceitaImportacaoEJaTemBackup() throws {
        contexto.insert(Conta(nome: "Banco", tipo: .corrente))
        try contexto.save()
        
        let conteudo = try ConteudoDoBanco.ler(contexto)
        
        #expect(conteudo.aceitaImportacao)
        #expect(conteudo.temOQueGuardarNoBackup)
        #expect(!conteudo.temOQueGuardarNasPlanilhas)
    }
    
    @Test func transferenciaBloqueiaAsImportacoes() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        contexto.insert(Transferencia(data: dia(2026, 11, 10), valor: d("100"),
                                      origemID: banco.id, destinoID: poupanca.id))
        try contexto.save()
        
        let conteudo = try ConteudoDoBanco.ler(contexto)
        
        #expect(!conteudo.aceitaImportacao)
        #expect(conteudo.temOQueGuardarNoBackup)
        #expect(throws: Backup.Erro.bancoNaoVazio) {
            try Backup(geradaEm: dia(2026, 11, 11)).gravar(em: contexto)
        }
    }
}
