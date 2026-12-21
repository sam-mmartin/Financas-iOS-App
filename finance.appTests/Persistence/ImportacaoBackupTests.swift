//
//  ImportacaoBackupTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ImportacaoBackupTests {
    let origem: ModelContainer
    let destino: ModelContainer
    let quando = dia(2026, 12, 2)

    init() throws {
        origem = try Banco.emMemoria()
        destino = try Banco.emMemoria()
    }

    private var contextoDestino: ModelContext { destino.mainContext }

    /// Banco com um pouco de tudo: categoria com orçamento, recorrência com categoria,
    /// despesa com categoria, recorrência, local e lembrete, e uma receita.
    private func preencherOrigem() throws -> Backup {
        let contexto = origem.mainContext
        let mercado = Categoria(nome: "Mercado", icone: "cart", orcamentoMensal: d("800"))
        contexto.insert(mercado)

        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5), categoria: mercado)
        aluguel.ultimoMesGerado = dia(2026, 12, 1, hora: 0)
        contexto.insert(aluguel)

        let despesa = Despesa(descricao: "Aluguel", valor: d("990"), data: dia(2026, 12, 5),
                              formaPagamento: .debito, categoria: mercado)
        despesa.recorrencia = aluguel
        despesa.lembrete = dia(2026, 12, 4, hora: 9)
        despesa.local = Local(latitude: -23.5505, longitude: -46.6333, nome: "Centro")
        contexto.insert(despesa)

        contexto.insert(Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 12, 1),
                                origem: .salario, dataRecebimento: dia(2026, 12, 1)))
        try contexto.save()

        return try Backup(de: contexto, geradaEm: quando)
    }

    // MARK: - Ida e volta

    @Test func exportarImportarEExportarDaOMesmoBackup() throws {
        let copia = try preencherOrigem()

        let total = try copia.gravar(em: contextoDestino)

        #expect(total.despesas == 1)
        #expect(total.receitas == 1)
        #expect(try Backup(de: contextoDestino, geradaEm: quando) == copia)
    }

    @Test func relacoesSaoReligadas() throws {
        try preencherOrigem().gravar(em: contextoDestino)

        let despesa = try #require(try contextoDestino.fetch(FetchDescriptor<Despesa>()).first)
        let recorrencia = try #require(try contextoDestino.fetch(FetchDescriptor<Recorrencia>()).first)

        #expect(despesa.categoria?.nome == "Mercado")
        #expect(despesa.recorrencia === recorrencia)
        #expect(recorrencia.categoria === despesa.categoria)
        #expect(despesa.lembrete == dia(2026, 12, 4, hora: 9))
        #expect(recorrencia.ultimoMesGerado == dia(2026, 12, 1, hora: 0))
    }

    // MARK: - Banco de destino

    @Test func bancoComLancamentosRecusaSemGravarNada() throws {
        let copia = try preencherOrigem()
        contextoDestino.insert(Receita(descricao: "Outra", valor: d("10"), data: dia(2026, 12, 1), origem: .outra))
        try contextoDestino.save()

        #expect(throws: Backup.Erro.bancoNaoVazio) {
            try copia.gravar(em: contextoDestino)
        }
        #expect(try contextoDestino.fetchCount(FetchDescriptor<Categoria>()) == 0)
    }

    @Test func categoriaComMesmoNomeEhReaproveitada() throws {
        let copia = try preencherOrigem()
        let existente = Categoria(nome: "mercado", icone: "basket")       // outra grafia, outro id
        contextoDestino.insert(existente)
        try contextoDestino.save()

        try copia.gravar(em: contextoDestino)

        let categorias = try contextoDestino.fetch(FetchDescriptor<Categoria>())
        let despesa = try #require(try contextoDestino.fetch(FetchDescriptor<Despesa>()).first)
        #expect(categorias.count == 1)
        #expect(despesa.categoria === existente)
    }

    @Test func importacaoNaoEntraNoDesfazer() throws {
        let copia = try preencherOrigem()
        let desfazer = UndoManager()
        contextoDestino.undoManager = desfazer

        try copia.gravar(em: contextoDestino)

        #expect(!desfazer.canUndo)
    }

    @Test func formaDesconhecidaVoltaComoEstava() throws {
        var copia = try preencherOrigem()
        copia.despesas[0].formaPagamento = "cheque"

        try copia.gravar(em: contextoDestino)

        let despesa = try #require(try contextoDestino.fetch(FetchDescriptor<Despesa>()).first)
        #expect(despesa.formaPagamentoRaw == "cheque")
        #expect(despesa.formaPagamento == .outro)               // na tela, aparece como "Outro"
    }
    
    @Test func categoriaComMesmoIdEOutroNomeNaoDuplicaOId() throws {
        let copia = try preencherOrigem()
        let renomeada = Categoria(nome: "Supermercado", icone: "cart")
        renomeada.id = copia.categorias[0].id                // mesmo id, outro nome
        contextoDestino.insert(renomeada)
        try contextoDestino.save()

        try copia.gravar(em: contextoDestino)

        let categorias = try contextoDestino.fetch(FetchDescriptor<Categoria>())
        let despesa = try #require(try contextoDestino.fetch(FetchDescriptor<Despesa>()).first)

        #expect(categorias.count == 2)
        #expect(Set(categorias.map(\.id)).count == 2)        // nenhum id repetido
        #expect(despesa.categoria?.nome == "Mercado")        // ligada à categoria certa
    }
    
    // MARK: - Contas
    
    /// Origem com uma conta usada pela recorrência, pela despesa e pela receita.
    private func preencherOrigemComContas() throws -> Backup {
        let contexto = origem.mainContext
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1500"))
        let cartao = Conta(nome: "Banco", tipo: .poupanca, saldoInicial: d("-300"))
        contexto.insert(banco)
        contexto.insert(cartao)
        
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5))
        aluguel.conta = banco
        aluguel.ultimoMesGerado = dia(2026, 12, 1, hora: 0)
        contexto.insert(aluguel)
        
        Despesa.registrar(descricao: "Mercado", valor: d("230.50"), data: dia(2026, 12, 3), forma: .credito,
                          dataPagamento: dia(2026, 12, 3), conta: cartao, em: contexto)
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 12, 1),
                              origem: .salario, dataRecebimento: dia(2026, 12, 1))
        salario.conta = banco
        contexto.insert(salario)
        try contexto.save()
        
        return try Backup(de: contexto, geradaEm: quando)
    }
    
    @Test func exportarImportarEExportarComContasDaOMesmoBackup() throws {
        let copia = try preencherOrigemComContas()
        
        try copia.gravar(em: contextoDestino)
        
        #expect(try Backup(de: contextoDestino, geradaEm: quando) == copia)
    }
    
    @Test func lancamentosVoltamLigadosAsContas() throws {
        try preencherOrigemComContas().gravar(em: contextoDestino)
        
        let mercado = try #require(try contextoDestino.fetch(FetchDescriptor<Despesa>()).first)
        let salario = try #require(try contextoDestino.fetch(FetchDescriptor<Receita>()).first)
        let aluguel = try #require(try contextoDestino.fetch(FetchDescriptor<Recorrencia>()).first)
        
        #expect(mercado.conta?.tipo == .poupanca)
        #expect(salario.conta?.tipo == .corrente)
        #expect(aluguel.conta === salario.conta)
        #expect(mercado.conta?.saldoInicial == d("-300"))
    }
    
    @Test func contaComMesmoNomeETipoEhReaproveitadaComOSaldoDoApp() throws {
        let copia = try preencherOrigemComContas()
        let existente = Conta(nome: "banco", tipo: .corrente, saldoInicial: d("42"))
        contextoDestino.insert(existente)
        try contextoDestino.save()
        
        try copia.gravar(em: contextoDestino)
        
        let contas = try contextoDestino.fetch(FetchDescriptor<Conta>())
        let salario = try #require(try contextoDestino.fetch(FetchDescriptor<Receita>()).first)
        
        #expect(contas.count == 2)                          // a corrente reaproveitada e o cartão novo
        #expect(salario.conta === existente)
        #expect(existente.saldoInicial == d("42"))          // o saldo do app fica
    }
    
    @Test func contaComMesmoIdEOutroNomeNaoDuplicaOId() throws {
        let copia = try preencherOrigemComContas()
        let outra = Conta(nome: "Poupança", tipo: .poupanca)
        outra.id = copia.contas[0].id
        contextoDestino.insert(outra)
        try contextoDestino.save()
        
        try copia.gravar(em: contextoDestino)
        
        let contas = try contextoDestino.fetch(FetchDescriptor<Conta>())
        #expect(contas.count == 3)
        #expect(Set(contas.map(\.id)).count == 3)
    }
    
    @Test func backupDaVersao1RestauraSemContas() throws {
        var copia = try preencherOrigem()
        copia.versao = 1
        let dados = try Backup.codificar(copia)
        
        try Backup.decodificar(dados).gravar(em: contextoDestino)
        
        #expect(try contextoDestino.fetchCount(FetchDescriptor<Conta>()) == 0)
        #expect(try contextoDestino.fetch(FetchDescriptor<Despesa>()).first?.conta == nil)
    }
    
    // MARK: - Transferências
    
    private func preencherOrigemComTransferencia() throws -> Backup {
        let contexto = origem.mainContext
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1500"))
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        contexto.insert(Transferencia(data: dia(2026, 12, 1), valor: d("500"),
                                      origemID: banco.id, destinoID: poupanca.id, observacao: "Reserva"))
        try contexto.save()
        
        return try Backup(de: contexto, geradaEm: quando)
    }
    
    @Test func exportarImportarEExportarComTransferenciasDaOMesmoBackup() throws {
        let copia = try preencherOrigemComTransferencia()
        
        let total = try copia.gravar(em: contextoDestino)
        
        #expect(total.transferencias == 1)
        #expect(try Backup(de: contextoDestino, geradaEm: quando) == copia)
    }
    
    @Test func transferenciaSegueAContaReaproveitada() throws {
        let copia = try preencherOrigemComTransferencia()
        let existente = Conta(nome: "banco", tipo: .corrente, saldoInicial: d("42"))   // outro id
        contextoDestino.insert(existente)
        try contextoDestino.save()
        
        try copia.gravar(em: contextoDestino)
        
        let transferencia = try #require(try contextoDestino.fetch(FetchDescriptor<Transferencia>()).first)
        #expect(transferencia.origemID == existente.id)
        #expect(try SaldoMensalDaConta.saldoAgora(existente, agora: dia(2026, 12, 2), em: contextoDestino)
                == d("-458"))                                  // 42 − 500
    }
}
