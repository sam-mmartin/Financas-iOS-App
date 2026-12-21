//
//  BackupAplicacaoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct BackupAplicacaoTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    /// Um pouco de tudo, com todas as relações.
    private func completa() -> Backup {
        let mercado = UUID(), banco = UUID(), poupanca = UUID(), aluguel = UUID()
        
        return Backup(
            geradaEm: dia(2026, 12, 1),
            categorias: [.init(id: mercado, nome: "Mercado", icone: "cart", orcamentoMensal: ValorSalvo(d("800")))],
            contas: [.init(id: banco, nome: "Banco", tipo: "corrente", saldoInicial: ValorSalvo(d("1500.10"))),
                     .init(id: poupanca, nome: "Cripto", tipo: "criptomoeda", saldoInicial: ValorSalvo(0))],
            recorrencias: [.init(id: aluguel, descricao: "Aluguel", valor: ValorSalvo(d("990")), formaPagamento: "pix",
                                 diaDoMes: 5, inicio: dia(2026, 11, 5), fim: dia(2027, 11, 1),
                                 ultimoMesGerado: dia(2026, 12, 1), categoria: mercado, conta: banco)],
            despesas: [.init(id: UUID(), descricao: "Aluguel", valor: ValorSalvo(d("990")), data: dia(2026, 12, 5),
                             formaPagamento: "cheque", dataPagamento: nil, lembrete: dia(2026, 12, 4, hora: 9),
                             local: Local(latitude: -23.5, longitude: -46.6, nome: "Centro"),
                             categoria: mercado, recorrencia: aluguel, conta: banco)],
            receitas: [.init(id: UUID(), descricao: "Salário", valor: ValorSalvo(d("7300")), data: dia(2026, 12, 1),
                             origem: "salario", dataRecebimento: dia(2026, 12, 1), conta: banco)],
            transferencias: [.init(id: UUID(), data: dia(2026, 12, 2), valor: ValorSalvo(d("500")),
                                   origem: banco, destino: poupanca, observacao: "Reserva")])
    }
    
    @Test func bancoVazioFicaIgualACopia() throws {
        let copia = completa()
        let diferenca = try copia.aplicar(em: contexto)
        
        #expect(try Backup(de: contexto).mesmosDados(que: copia))
        #expect(diferenca.novos == 7)
        #expect(!contexto.hasChanges)
    }
    
    @Test func aplicarDeNovoNaoMudaNada() throws {
        let copia = completa()
        try copia.aplicar(em: contexto)
        
        #expect(try copia.aplicar(em: contexto).vazia)
    }
    
    @Test func alteradoContinuaSendoOMesmoRegistro() throws {
        var copia = completa()
        try copia.aplicar(em: contexto)
        let antes = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        
        copia.despesas[0].valor = ValorSalvo(d("1050"))
        copia.despesas[0].dataPagamento = dia(2026, 12, 5)
        let diferenca = try copia.aplicar(em: contexto)
        
        let despesas = try contexto.fetch(FetchDescriptor<Despesa>())
        #expect(diferenca.texto == "1 alterado")
        #expect(despesas.count == 1)
        #expect(despesas.first === antes)
        #expect(antes.valor == d("1050"))
        #expect(antes.paga)
    }
    
    @Test func excluidosSaemDoBanco() throws {
        var copia = completa()
        try copia.aplicar(em: contexto)
        
        // A conta excluída no outro aparelho: os lançamentos ficam, sem conta.
        let banco = copia.contas[0].id
        copia.contas.removeAll { $0.id == banco }
        copia.transferencias = []
        copia.recorrencias[0].conta = nil
        copia.despesas[0].conta = nil
        copia.receitas = []
        try copia.aplicar(em: contexto)
        
        #expect(try Backup(de: contexto).mesmosDados(que: copia))
        #expect(try contexto.fetch(FetchDescriptor<Despesa>()).first?.conta == nil)
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 0)
    }
    
    @Test func naoEntraNoDesfazer() throws {
        let desfazer = UndoManager()
        contexto.undoManager = desfazer
        
        try completa().aplicar(em: contexto)
        
        #expect(!desfazer.canUndo)
    }
    
    @Test func copiaInvalidaNaoMudaOBanco() throws {
        let copia = completa()
        try copia.aplicar(em: contexto)
        
        var estragada = copia
        estragada.despesas[0].descricao = "  "
        
        #expect(throws: Backup.Erro.self) { try estragada.aplicar(em: contexto) }
        #expect(try Backup(de: contexto).mesmosDados(que: copia))
    }
}
