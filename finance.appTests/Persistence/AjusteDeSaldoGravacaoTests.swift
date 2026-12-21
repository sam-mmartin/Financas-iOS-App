//
//  AjusteDeSaldoGravacaoTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct AjusteDeSaldoGravacaoTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let agora = dia(2026, 12, 10)
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func conta(_ tipo: TipoConta = .corrente, inicial: String = "1000") throws -> Conta {
        let conta = Conta(nome: "Banco", tipo: tipo, saldoInicial: d(inicial))
        contexto.insert(conta)
        try contexto.save()
        return conta
    }
    
    private func ajustar(_ conta: Conta, para real: String) throws -> AjusteDeSaldo.Lancamento {
        let resultado = try AjusteDeSaldo.ajustar(conta, para: d(real), em: contexto,
                                                  agora: agora, calendario: calendario)
        try contexto.save()
        return resultado
    }
    
    private func saldoAgora(_ conta: Conta) throws -> Decimal {
        try SaldoMensalDaConta.saldoAgora(conta, agora: agora, em: contexto)
    }
    
    @Test func realMaiorGravaReceitaDesconhecida() throws {
        let banco = try conta()
        
        #expect(try ajustar(banco, para: "1050") == .receita(d("50")))
        
        let receita = try #require(try contexto.fetch(FetchDescriptor<Receita>()).first)
        #expect(receita.descricao == "Desconhecido")
        #expect(receita.valor == d("50"))
        #expect(receita.origem == .outra)
        #expect(receita.dataRecebimento == agora)
        #expect(receita.conta === banco)
        #expect(try saldoAgora(banco) == d("1050"))
    }
    
    @Test func realMenorGravaDespesaDesconhecidaJaPaga() throws {
        let banco = try conta()
        
        #expect(try ajustar(banco, para: "920") == .despesa(d("80")))
        
        let despesa = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        #expect(despesa.descricao == "Desconhecido")
        #expect(despesa.valor == d("80"))
        #expect(despesa.formaPagamento == .outro)
        #expect(despesa.dataPagamento == agora)
        #expect(despesa.lembrete == nil)
        #expect(despesa.categoria == nil)
        #expect(despesa.conta === banco)
        #expect(try saldoAgora(banco) == d("920"))
    }
    
    @Test func saldoIgualNaoGravaNada() throws {
        let banco = try conta()
        
        #expect(try ajustar(banco, para: "1000") == .nenhum)
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 0)
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 0)
    }
    
    @Test func consideraOsLancamentosJaRegistrados() throws {
        let banco = try conta()
        Despesa.registrar(descricao: "Mercado", valor: d("200"), data: dia(2026, 12, 3), forma: .debito,
                          dataPagamento: dia(2026, 12, 3), conta: banco, em: contexto)
        try contexto.save()
        
        // Registrado: 800. No extrato: 750. Faltou registrar R$ 50.
        #expect(try ajustar(banco, para: "750") == .despesa(d("50")))
        #expect(try saldoAgora(banco) == d("750"))
    }
    
    @Test func saldoNegativoEhAceito() throws {
        let banco = try conta(inicial: "0")                  // cheque especial
        
        #expect(try ajustar(banco, para: "-310.40") == .despesa(d("310.40")))
        #expect(try saldoAgora(banco) == d("-310.40"))
    }
    
    @Test func valorComTresCasasEhRecusado() throws {
        let banco = try conta()
        
        #expect(throws: AjusteDeSaldo.Erro.casasDemais) {
            try AjusteDeSaldo.ajustar(banco, para: d("1000.005"), em: contexto,
                                      agora: agora, calendario: calendario)
        }
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 0)
    }
    
    @Test func lancamentoDoAjustePassaNaValidacaoDoBackup() throws {
        let banco = try conta()
        _ = try ajustar(banco, para: "1234.56")
        
        #expect(Backup.problemaParaRestaurar(em: contexto) == nil)
    }
}
