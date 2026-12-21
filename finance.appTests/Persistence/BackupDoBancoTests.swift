//
//  BackupDoBancoTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct BackupDoBancoTests {
    let container: ModelContainer

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }

    @Test func fotografaTudoComAsRelacoes() throws {
        let mercado = Categoria(nome: "Mercado", icone: "cart", orcamentoMensal: d("800"))
        contexto.insert(mercado)

        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5), categoria: mercado)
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

        let copia = try Backup(de: contexto, geradaEm: dia(2026, 12, 2))

        #expect(copia.categorias.map(\.id) == [mercado.id])
        #expect(copia.categorias.first?.orcamentoMensal == ValorSalvo(d("800")))
        #expect(copia.recorrencias.first?.categoria == mercado.id)

        let salva = try #require(copia.despesas.first)
        #expect(salva.id == despesa.id)
        #expect(salva.valor == ValorSalvo(d("990")))
        #expect(salva.formaPagamento == "debito")
        #expect(salva.categoria == mercado.id)
        #expect(salva.recorrencia == aluguel.id)
        #expect(salva.lembrete == dia(2026, 12, 4, hora: 9))
        #expect(salva.local == Local(latitude: -23.5505, longitude: -46.6333, nome: "Centro"))

        #expect(copia.receitas.first?.origem == "salario")
        try copia.validar()                                 // as referências fecham
    }

    @Test func duasExportacoesDoMesmoBancoDaoOMesmoTexto() throws {
        for descricao in ["B", "A", "C"] {                  // mesma data: o empate vai pelo id
            contexto.insert(Despesa(descricao: descricao, valor: d("10"), data: dia(2026, 12, 1),
                                    formaPagamento: .pix))
        }
        try contexto.save()

        let primeira = try Backup.codificar(Backup(de: contexto, geradaEm: dia(2026, 12, 2)))
        let segunda = try Backup.codificar(Backup(de: contexto, geradaEm: dia(2026, 12, 2)))

        #expect(primeira == segunda)
    }
    
    /// A ordem do arquivo vem do banco (data, descrição e id), não de um sort em memória.
    @Test func despesasSaemEmOrdemCronologicaComIdNoEmpate() throws {
        let primeiro = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let segundo = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        
        for id in [segundo, primeiro] {                     // fora de ordem, de propósito
            let cafe = Despesa(descricao: "Café", valor: d("5"), data: dia(2026, 12, 1), formaPagamento: .pix)
            cafe.id = id
            contexto.insert(cafe)
        }
        let anterior = Despesa(descricao: "Pão", valor: d("8"), data: dia(2026, 11, 30), formaPagamento: .pix)
        contexto.insert(anterior)
        try contexto.save()
        
        let copia = try Backup(de: contexto, geradaEm: dia(2026, 12, 2))
        
        #expect(copia.despesas.map(\.id) == [anterior.id, primeiro, segundo])
    }

    @Test func formaDesconhecidaViajaComoEsta() throws {
        let despesa = Despesa(descricao: "Cheque", valor: d("50"), data: dia(2026, 12, 1), formaPagamento: .outro)
        despesa.formaPagamentoRaw = "cheque"
        contexto.insert(despesa)
        try contexto.save()

        #expect(try Backup(de: contexto).despesas.first?.formaPagamento == "cheque")
    }

    @Test func bancoVazioDoBackupVazio() throws {
        let copia = try Backup(de: contexto, geradaEm: dia(2026, 12, 2))
        #expect(copia == Backup(geradaEm: dia(2026, 12, 2)))
    }
    
    // MARK: - Problema para restaurar
    
    @Test func bancoCertoNaoTemProblema() throws {
        contexto.insert(Despesa(descricao: "Mercado", valor: d("230.50"), data: dia(2026, 12, 1),
                                formaPagamento: .pix))
        try contexto.save()
        
        #expect(Backup.problemaParaRestaurar(em: contexto) == nil)
    }
    
    @Test func bancoVazioNaoTemProblema() {
        #expect(Backup.problemaParaRestaurar(em: contexto) == nil)
    }
    
    /// Gravado direto, sem passar pelas regras dos formulários.
    @Test func despesaSemDescricaoApareceComoProblema() throws {
        contexto.insert(Despesa(descricao: "", valor: d("10"), data: dia(2026, 12, 1), formaPagamento: .pix))
        try contexto.save()
        
        let problema = try #require(Backup.problemaParaRestaurar(em: contexto))
        #expect(problema.contains("despesa"))
    }
    
    @Test func valorComTresCasasApareceComoProblema() throws {
        contexto.insert(Despesa(descricao: "Café", valor: d("10.005"), data: dia(2026, 12, 1),
                                formaPagamento: .pix))
        try contexto.save()
        
        let problema = try #require(Backup.problemaParaRestaurar(em: contexto))
        #expect(problema.contains("Café"))
    }
    
    // MARK: - Contas
    
    @Test func fotografaAsContasEAsReferencias() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        contexto.insert(banco)
        
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5))
        aluguel.conta = banco
        contexto.insert(aluguel)
        Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 12, 1), forma: .boleto,
                          conta: banco, em: contexto)
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 12, 1), origem: .salario)
        salario.conta = banco
        contexto.insert(salario)
        try contexto.save()
        
        let copia = try Backup(de: contexto, geradaEm: dia(2026, 12, 2))
        
        #expect(copia.contas == [.init(id: banco.id, nome: "Banco", tipo: "corrente",
                                       saldoInicial: ValorSalvo(d("1000")))])
        #expect(copia.recorrencias.first?.conta == banco.id)
        #expect(copia.despesas.first?.conta == banco.id)
        #expect(copia.receitas.first?.conta == banco.id)
        try copia.validar()
    }
    
    @Test func tipoDeContaDesconhecidoViajaComoEsta() throws {
        let conta = Conta(nome: "Cripto", tipo: .outra)
        conta.tipoRaw = "criptomoeda"
        contexto.insert(conta)
        try contexto.save()
        
        #expect(try Backup(de: contexto).contas.first?.tipo == "criptomoeda")
    }
    
    @Test func fotografaAsTransferencias() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        let transferencia = Transferencia(data: dia(2026, 12, 1), valor: d("500"),
                                          origemID: banco.id, destinoID: poupanca.id, observacao: "Reserva")
        contexto.insert(transferencia)
        try contexto.save()
        
        let copia = try Backup(de: contexto, geradaEm: dia(2026, 12, 2))
        
        #expect(copia.transferencias == [.init(id: transferencia.id, data: dia(2026, 12, 1),
                                               valor: ValorSalvo(d("500")),
                                               origem: banco.id, destino: poupanca.id,
                                               observacao: "Reserva")])
        try copia.validar()
    }
    
    // MARK: - Leitura em lotes
    
    private func preencherVarios(despesas: Int, receitas: Int) throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let mercado = Categoria(nome: "Mercado")
        contexto.insert(banco)
        contexto.insert(mercado)
        
        for numero in 1...despesas {
            Despesa.registrar(descricao: "Despesa \(numero)", valor: d("\(numero)"), data: dia(2026, 11, numero),
                              forma: .pix, categoria: mercado, conta: banco, em: contexto)
        }
        
        for numero in 1...receitas {
            let receita = Receita(descricao: "Receita \(numero)", valor: d("\(numero)"),
                                  data: dia(2026, 11, numero), origem: .outra)
            contexto.insert(receita)
            receita.conta = banco
        }
        
        try contexto.save()
    }
    
    @Test func emPartesLeOMesmoQueDeUmaVez() async throws {
        try preencherVarios(despesas: 5, receitas: 3)      // lote 2: vários lotes, o último incompleto
        
        let deUmaVez = try Backup(de: contexto, geradaEm: dia(2026, 12, 2))
        let emPartes = try await Backup.lerEmPartes(de: contexto, lote: 2, geradaEm: dia(2026, 12, 2))
        
        #expect(emPartes == deUmaVez)
        #expect(emPartes.despesas.count == 5)
    }
    
    @Test func loteExatoNaoRepeteNemPerde() async throws {
        try preencherVarios(despesas: 4, receitas: 2)      // múltiplos exatos do lote
        
        let emPartes = try await Backup.lerEmPartes(de: contexto, lote: 2, geradaEm: dia(2026, 12, 2))
        
        #expect(emPartes.despesas.map(\.descricao) == ["Despesa 1", "Despesa 2", "Despesa 3", "Despesa 4"])
        #expect(emPartes.receitas.count == 2)
    }
    
    @Test func emPartesApontaOMesmoProblema() async throws {
        contexto.insert(Despesa(descricao: "", valor: d("10"), data: dia(2026, 12, 1), formaPagamento: .pix))
        try contexto.save()
        
        let emPartes = await Backup.problemaParaRestaurarEmPartes(em: contexto, lote: 2)
        
        #expect(emPartes != nil)
        #expect(emPartes == Backup.problemaParaRestaurar(em: contexto))
    }
    
    @Test func bancoCertoNaoTemProblemaEmPartes() async throws {
        try preencherVarios(despesas: 3, receitas: 1)
        
        #expect(await Backup.problemaParaRestaurarEmPartes(em: contexto, lote: 2) == nil)
    }
}
