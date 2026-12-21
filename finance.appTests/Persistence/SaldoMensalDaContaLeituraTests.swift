//
//  SaldoMensalDaContaLeituraTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct SaldoMensalDaContaLeituraTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func mes(_ ano: Int, _ numero: Int) -> Mes {
        Mes(contendo: dia(ano, numero, 15), calendario: calendario)
    }
    
    /// Banco com R$ 1.000 de saldo inicial; uma poupança e um café sem conta,
    /// que não podem entrar no saldo do banco.
    private func preencher() throws -> Conta {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 11, 5),
                              origem: .salario, dataRecebimento: dia(2026, 11, 5))
        salario.conta = banco
        contexto.insert(salario)
        
        Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 20), forma: .boleto,
                          dataPagamento: dia(2026, 12, 2), conta: banco, em: contexto)
        Despesa.registrar(descricao: "Internet", valor: d("100"), data: dia(2026, 11, 25), forma: .pix,
                          conta: banco, em: contexto)                                   // pendente
        Despesa.registrar(descricao: "Guardado", valor: d("500"), data: dia(2026, 11, 6), forma: .pix,
                          dataPagamento: dia(2026, 11, 6), conta: poupanca, em: contexto)
        Despesa.registrar(descricao: "Café", valor: d("8"), data: dia(2026, 11, 7), forma: .pix,
                          dataPagamento: dia(2026, 11, 7), em: contexto)
        try contexto.save()
        
        return banco
    }
    
    @Test func lerTransportaOSaldoEntreOsMeses() throws {
        let banco = try preencher()
        
        let novembro = try SaldoMensalDaConta.ler(banco, mes: mes(2026, 11), em: contexto)
        let dezembro = try SaldoMensalDaConta.ler(banco, mes: mes(2026, 12), em: contexto)
        
        #expect(novembro.atual == d("8300"))               // 1000 + 7300
        #expect(novembro.previsto == d("8080"))            // − luz − internet
        #expect(dezembro.abertura == novembro.atual)
        #expect(dezembro.saidas == d("120"))               // a luz, paga em 2/12
        #expect(dezembro.atual == d("8180"))
        #expect(dezembro.previsto == d("8080"))            // a internet segue pendente
    }
    
    @Test func saldoAgoraIgnoraOQueAindaNaoAconteceu() throws {
        let banco = try preencher()
        
        #expect(try SaldoMensalDaConta.saldoAgora(banco, agora: dia(2026, 12, 1), em: contexto)
                == d("8300"))
        #expect(try SaldoMensalDaConta.saldoAgora(banco, agora: dia(2026, 12, 3), em: contexto)
                == d("8180"))
    }
    
    @Test func contaSemLancamentosEhOSaldoInicial() throws {
        let carteira = Conta(nome: "Carteira", tipo: .carteira, saldoInicial: d("150"))
        contexto.insert(carteira)
        try contexto.save()
        
        let saldo = try SaldoMensalDaConta.ler(carteira, mes: mes(2026, 11), em: contexto)
        
        #expect(saldo.atual == d("150"))
        #expect(saldo.previsto == d("150"))
    }
    
    // MARK: - Todas as contas de uma vez
    
    /// As duas rotas (uma conta por vez e todas de uma vez) dão o mesmo saldo.
    @Test func porContaDaOMesmoSaldoQueUmaContaPorVez() throws {
        let banco = try preencher()
        let carteira = Conta(nome: "Carteira", tipo: .carteira, saldoInicial: d("50"))
        contexto.insert(carteira)
        contexto.insert(Transferencia(data: dia(2026, 11, 8), valor: d("200"),
                                      origemID: banco.id, destinoID: carteira.id))
        try contexto.save()
        
        let porConta = try SaldoMensalDaConta.movimentosPorConta(em: contexto)
        
        for conta in try contexto.fetch(FetchDescriptor<Conta>()) {
            for m in [mes(2026, 10), mes(2026, 11), mes(2026, 12)] {
                let sozinha = try SaldoMensalDaConta.ler(conta, mes: m, em: contexto)
                let juntas = SaldoMensalDaConta(mes: m, inicial: conta.saldoInicial,
                                                movimentos: porConta[conta.id] ?? [])
                
                #expect(juntas == sozinha, "\(conta.nome) em \(m.inicio)")
            }
        }
    }
    
    @Test func lancamentoSemContaNaoEntraEmNenhuma() throws {
        _ = try preencher()                          // o café não tem conta
        
        let porConta = try SaldoMensalDaConta.movimentosPorConta(em: contexto)
        
        #expect(porConta.values.joined().count == 4)  // salário, luz e internet no banco; guardado na poupança
    }
    
    @Test func semContasNemLancamentosNadaVolta() throws {
        #expect(try SaldoMensalDaConta.movimentosPorConta(em: contexto).isEmpty)
    }
}
