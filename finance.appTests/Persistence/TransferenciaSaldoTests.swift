//
//  TransferenciaSaldoTests.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct TransferenciaSaldoTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    private var novembro: Mes { Mes(contendo: dia(2026, 11, 15), calendario: calendario) }
    private var dezembro: Mes { Mes(contendo: dia(2026, 12, 15), calendario: calendario) }
    
    private func transferir(_ valor: String, de origem: Conta, para destino: Conta, em data: Date) {
        contexto.insert(Transferencia(data: data, valor: d(valor), origemID: origem.id, destinoID: destino.id))
    }
    
    @Test func saiDaOrigemEEntraNoDestino() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        transferir("300", de: banco, para: poupanca, em: dia(2026, 11, 10))
        try contexto.save()
        
        #expect(try SaldoMensalDaConta.ler(banco, mes: novembro, em: contexto).atual == d("700"))
        #expect(try SaldoMensalDaConta.ler(poupanca, mes: novembro, em: contexto).atual == d("300"))
        #expect(try SaldoMensalDaConta.ler(poupanca, mes: novembro, em: contexto).previsto == d("300"))
    }
    
    @Test func passaParaOMesSeguinte() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        transferir("300", de: banco, para: poupanca, em: dia(2026, 11, 10))
        try contexto.save()
        
        let bancoEmDezembro = try SaldoMensalDaConta.ler(banco, mes: dezembro, em: contexto)
        
        #expect(bancoEmDezembro.abertura == d("700"))
        #expect(try SaldoMensalDaConta.ler(poupanca, mes: dezembro, em: contexto).abertura == d("300"))
    }
    
    @Test func entreContasComunsNaoMudaODisponivel() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        let carteira = Conta(nome: "Carteira", tipo: .carteira)
        contexto.insert(banco)
        contexto.insert(carteira)
        transferir("200", de: banco, para: carteira, em: dia(2026, 11, 10))
        try contexto.save()
        
        let resumo = try ResumoDasContas.ler(mes: novembro, em: contexto)
        
        #expect(resumo.disponivel == d("1000"))
    }
    
    @Test func outraContaNaoEnxergaATransferencia() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        let carteira = Conta(nome: "Carteira", tipo: .carteira, saldoInicial: d("50"))
        contexto.insert(banco)
        contexto.insert(poupanca)
        contexto.insert(carteira)
        transferir("300", de: banco, para: poupanca, em: dia(2026, 11, 10))
        try contexto.save()
        
        #expect(try Transferencia.movimentos(da: carteira, em: contexto).isEmpty)
        #expect(try SaldoMensalDaConta.ler(carteira, mes: novembro, em: contexto).atual == d("50"))
    }
}
