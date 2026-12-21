//
//  NotificadorTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct NotificadorTests {
    let container: ModelContainer
    let agora = dia(2026, 11, 10)

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }

    @discardableResult
    private func despesa(_ descricao: String, lembrete: Date?, paga: Bool = false) -> Despesa {
        let nova = Despesa(descricao: descricao, valor: d("10"), data: dia(2026, 12, 1),
                           formaPagamento: .pix, dataPagamento: paga ? dia(2026, 11, 1) : nil)
        nova.lembrete = lembrete
        contexto.insert(nova)
        return nova
    }

    @Test func soAPagarComLembreteFuturoEmOrdem() throws {
        despesa("depois", lembrete: dia(2026, 11, 20, hora: 9))
        despesa("paga", lembrete: dia(2026, 11, 15, hora: 9), paga: true)
        despesa("vencido", lembrete: dia(2026, 11, 1, hora: 9))
        despesa("sem lembrete", lembrete: nil)
        despesa("antes", lembrete: dia(2026, 11, 12, hora: 9))
        try contexto.save()

        let pendentes = try Notificador.pendentes(em: contexto, agora: agora)

        #expect(pendentes.map(\.descricao) == ["antes", "depois"])
    }

    @Test func respeitaOLimiteFicandoComOsMaisProximos() throws {
        for numero in [15, 11, 13, 12, 14] {
            despesa("dia \(numero)", lembrete: dia(2026, 11, numero, hora: 9))
        }
        try contexto.save()

        let pendentes = try Notificador.pendentes(em: contexto, agora: agora, limite: 3)

        #expect(pendentes.map(\.descricao) == ["dia 11", "dia 12", "dia 13"])
    }

    @Test func corpoComDataPorExtensoEValor() throws {
        let fuso = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        let corpo = Notificador.corpo(vencimento: dia(2026, 12, 5),
                                      valor: d("990"),
                                      locale: Locale(identifier: "pt_BR"),
                                      fuso: fuso)

        #expect(corpo.hasPrefix("Vence em 5 de dezembro • "))
        #expect(corpo.contains("990,00"))
    }
}
