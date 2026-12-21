//
//  RascunhoTransferenciaTests.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct RascunhoTransferenciaTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let agora = dia(2026, 11, 10, hora: 9)
    let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
    let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
    
    init() throws {
        container = try Banco.emMemoria()
        container.mainContext.insert(banco)
        container.mainContext.insert(poupanca)
        try container.mainContext.save()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func rascunho(valor: String? = "300", data: Date? = nil) -> RascunhoTransferencia {
        var rascunho = RascunhoTransferencia(agora: data ?? agora)
        rascunho.origem = banco
        rascunho.destino = poupanca
        rascunho.valor = valor.map { d($0) }
        return rascunho
    }
    
    // MARK: - Regras
    
    @Test func completaPodeSalvar() {
        #expect(rascunho().problema(agora: agora, calendario: calendario) == nil)
    }
    
    @Test func semOrigemOuDestino() {
        var semOrigem = rascunho()
        semOrigem.origem = nil
        var semDestino = rascunho()
        semDestino.destino = nil
        
        #expect(semOrigem.problema(agora: agora, calendario: calendario) == "Escolha de qual conta o dinheiro saiu.")
        #expect(semDestino.problema(agora: agora, calendario: calendario) == "Escolha para qual conta o dinheiro foi.")
    }
    
    @Test func mesmaContaRecusada() {
        var mesma = rascunho()
        mesma.destino = banco
        
        #expect(mesma.problema(agora: agora, calendario: calendario) == "A origem e o destino precisam ser contas diferentes.")
    }
    
    @Test(arguments: ["0", "-5"])
    func valorQueNaoEhMaiorQueZero(valor: String) {
        #expect(rascunho(valor: valor).problema(agora: agora, calendario: calendario) == "Informe um valor maior que zero.")
    }
    
    @Test func semValor() {
        #expect(rascunho(valor: nil).problema(agora: agora, calendario: calendario) == "Informe um valor maior que zero.")
    }
    
    @Test func casasDemais() {
        #expect(rascunho(valor: "10.555").problema(agora: agora, calendario: calendario) == "Use no máximo duas casas decimais (os centavos).")
    }
    
    @Test func mesmoDiaMaisTardeAceito() {
        let maisTarde = rascunho(data: dia(2026, 11, 10, hora: 18))
        #expect(maisTarde.problema(agora: agora, calendario: calendario) == nil)
    }
    
    @Test func diaSeguinteRecusado() {
        let amanha = rascunho(data: dia(2026, 11, 11))
        #expect(amanha.problema(agora: agora, calendario: calendario) == "A transferência precisa já ter acontecido: escolha hoje ou um dia anterior.")
    }
    
    // MARK: - Gravação
    
    @Test func novaEhGravada() throws {
        var nova = rascunho()
        nova.observacao = "  Reserva  "
        try nova.salvar(em: contexto, agora: agora, calendario: calendario)
        try contexto.save()
        
        let salva = try #require(try contexto.fetch(FetchDescriptor<Transferencia>()).first)
        
        #expect(salva.origemID == banco.id)
        #expect(salva.destinoID == poupanca.id)
        #expect(salva.valor == d("300"))
        #expect(salva.observacao == "Reserva")
    }
    
    @Test func invalidaNaoGrava() throws {
        #expect(throws: RascunhoTransferencia.Erro.self) {
            try rascunho(valor: "0").salvar(em: contexto, agora: agora, calendario: calendario)
        }
        #expect(try contexto.fetch(FetchDescriptor<Transferencia>()).isEmpty)
    }
    
    @Test func edicaoMudaAMesma() throws {
        let gravada = try rascunho().salvar(em: contexto, agora: agora, calendario: calendario)
        try contexto.save()
        
        var edicao = RascunhoTransferencia(editando: gravada, contas: [banco, poupanca])
        #expect(edicao.origem === banco)
        #expect(edicao.destino === poupanca)
        #expect(!edicao.ehNova)
        
        edicao.valor = d("450")
        edicao.origem = poupanca
        edicao.destino = banco
        try edicao.salvar(em: contexto, agora: agora, calendario: calendario)
        try contexto.save()
        
        let todas = try contexto.fetch(FetchDescriptor<Transferencia>())
        
        #expect(todas.count == 1)
        #expect(todas.first?.valor == d("450"))
        #expect(todas.first?.origemID == poupanca.id)
    }
    
    // MARK: - Exclusão de conta
    
    @Test func excluirContaApagaSoAsTransferenciasDela() throws {
        let carteira = Conta(nome: "Carteira", tipo: .carteira)
        contexto.insert(carteira)
        contexto.insert(Transferencia(data: agora, valor: d("300"), origemID: banco.id, destinoID: poupanca.id))
        contexto.insert(Transferencia(data: agora, valor: d("50"), origemID: carteira.id, destinoID: banco.id))
        contexto.insert(Transferencia(data: agora, valor: d("20"), origemID: carteira.id, destinoID: poupanca.id))
        try contexto.save()
        
        #expect(try banco.transferencias(em: contexto).count == 2)
        
        try banco.excluir(em: contexto)
        try contexto.save()
        
        let restantes = try contexto.fetch(FetchDescriptor<Transferencia>())
        
        #expect(restantes.map(\.valor) == [d("20")])
        #expect(try contexto.fetch(FetchDescriptor<Conta>()).map(\.nome).sorted() == ["Carteira", "Poupança"])
    }
    
    @Test func avisoAoExcluirConta() {
        #expect(Transferencia.avisoAoExcluirConta(quantidade: 0) == nil)
        #expect(Transferencia.avisoAoExcluirConta(quantidade: 1) == "A transferência dela também será apagada, e o saldo da outra conta muda.")
        #expect(Transferencia.avisoAoExcluirConta(quantidade: 3) == "As 3 transferências dela também serão apagadas, e o saldo das outras contas muda.")
    }
    
    @Test func avisoDaExclusaoJuntaUsosETransferencias() {
        let usos = UsosConta(despesas: 2, receitas: 0, recorrencias: 0)
        
        #expect(usos.aviso(comTransferencias: 0) == "2 despesa(s) ficarão sem conta.")
        #expect(usos.aviso(comTransferencias: 1)
                == "2 despesa(s) ficarão sem conta. A transferência dela também será apagada, e o saldo da outra conta muda.")
    }
    
    // MARK: - Tela
    
    @Test func inverterTrocaAsContas() {
        var r = rascunho()
        r.inverter()
        
        #expect(r.origem === poupanca)
        #expect(r.destino === banco)
    }
    
    @Test func edicaoAchaAsContasQuandoATelaTemALista() throws {
        let gravada = try rascunho().salvar(em: contexto, agora: agora, calendario: calendario)
        try contexto.save()
        
        var edicao = RascunhoTransferencia(editando: gravada, contas: [])
        #expect(edicao.origem == nil)
        
        edicao.acharContas([banco, poupanca])
        
        #expect(edicao.origem === banco)
        #expect(edicao.destino === poupanca)
    }
    
    @Test func nomesComOTipoQuandoONomeSeRepete() {
        let reserva = Conta(nome: "Banco", tipo: .poupanca)
        contexto.insert(reserva)
        let todas = [banco, reserva, poupanca]
        
        let transferencia = Transferencia(data: agora, valor: d("100"), origemID: banco.id, destinoID: reserva.id)
        let nomes = TransferenciaRowView.nomes(de: transferencia, em: todas)
        
        #expect(nomes.origem == "Banco · Conta corrente")
        #expect(nomes.destino == "Banco · Poupança")
        
        let semDestino = Transferencia(data: agora, valor: d("1"), origemID: poupanca.id, destinoID: UUID())
        #expect(TransferenciaRowView.nomes(de: semDestino, em: todas).destino == "Conta excluída")
    }
}
