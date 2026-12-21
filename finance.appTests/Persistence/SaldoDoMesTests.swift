//
//  SaldoDoMesTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct SaldoDoMesTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let hoje = dia(2026, 12, 2)
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    private var dezembro: Mes { Mes(contendo: hoje, calendario: calendario) }
    
    private func ler() -> SaldoDoMes.Leitura {
        SaldoDoMes.ler(mes: dezembro, banco: .success(container), hoje: hoje, calendario: calendario)
    }
    
    @Test func mesComValores() throws {
        contexto.insert(Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 12, 1),
                                origem: .salario, dataRecebimento: dia(2026, 12, 1)))
        contexto.insert(Receita(descricao: "Freela", valor: d("800"), data: dia(2026, 12, 20), origem: .freelance))
        contexto.insert(Despesa(descricao: "Luz", valor: d("120.50"), data: dia(2026, 12, 1),
                                formaPagamento: .pix, dataPagamento: dia(2026, 12, 1)))
        contexto.insert(Despesa(descricao: "Internet", valor: d("109.90"), data: dia(2026, 12, 10), formaPagamento: .pix))
        try contexto.save()
        
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("7869.60"),    // 8100 − 230,40
                                             saldoRealizado: d("7179.50"),   // 7300 − 120,50
                                             aPagar: d("109.90"),
                                             aReceber: d("800"))))
    }
    
    @Test func mesVazio() {
        #expect(ler() == .vazio)
    }
    
    /// Dezembro começou e o app ainda não abriu: o aluguel entra como a pagar.
    @Test func recorrenciaAindaNaoGeradaEntraComoAPagar() throws {
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5))
        aluguel.ultimoMesGerado = dia(2026, 11, 1)
        contexto.insert(aluguel)
        try contexto.save()
        
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("-990"), saldoRealizado: 0,
                                             aPagar: d("990"), aReceber: 0)))
    }
    
    @Test func bancoQueNaoAbriuEhFalhaENaoMesVazio() {
        let leitura = SaldoDoMes.ler(mes: dezembro, banco: .failure(CocoaError(.fileReadCorruptFile)),
                                     hoje: hoje, calendario: calendario)
        #expect(leitura == .falhou)
    }
    
    /// O widget lê o banco a cada atualização: a leitura seguinte enxerga o que
    /// o app gravou depois (aqui, a mesma conta já paga).
    @Test func leituraSeguinteEnxergaOQueFoiGravadoDepois() throws {
        let conta = Despesa(descricao: "Luz", valor: d("120"), data: dia(2026, 12, 1), formaPagamento: .pix)
        contexto.insert(conta)
        try contexto.save()
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("-120"), saldoRealizado: 0, aPagar: d("120"), aReceber: 0)))
        
        conta.marcarComoPaga(em: dia(2026, 12, 2))
        try contexto.save()
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("-120"), saldoRealizado: d("-120"), aPagar: 0, aReceber: 0)))
    }
    
    // MARK: - Contas
    
    @Test func contaComumEntraNoSaldo() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        contexto.insert(banco)
        let luz = Despesa(descricao: "Luz", valor: d("120"), data: dia(2026, 12, 1),
                          formaPagamento: .boleto, dataPagamento: dia(2026, 12, 1))
        contexto.insert(luz)
        luz.conta = banco
        contexto.insert(Despesa(descricao: "Internet", valor: d("109.90"), data: dia(2026, 12, 10), formaPagamento: .pix))
        try contexto.save()
        
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("770.10"),   // 880 − 109,90
                                             saldoRealizado: d("880"),     // 1000 − 120
                                             aPagar: d("109.90"),
                                             aReceber: 0)))
    }
    
    @Test func contasSemLancamentosMostramOSaldo() throws {
        contexto.insert(Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("500")))
        try contexto.save()
        
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("500"), saldoRealizado: d("500"),
                                             aPagar: 0, aReceber: 0)))
    }
    
    /// Dezembro começou sem o app abrir: o aluguel da conta sai do previsto dela.
    @Test func recorrenciaAindaNaoGeradaComContaSaiDoPrevisto() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("2000"))
        contexto.insert(banco)
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5))
        aluguel.ultimoMesGerado = dia(2026, 11, 1)
        contexto.insert(aluguel)
        aluguel.conta = banco
        try contexto.save()
        
        #expect(ler() == .valores(SaldoDoMes(saldoPrevisto: d("1010"), saldoRealizado: d("2000"),
                                             aPagar: d("990"), aReceber: 0)))
    }
}
