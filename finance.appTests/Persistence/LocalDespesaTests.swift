//
//  LocalDespesaTests.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import Testing
@testable import finance_app

@MainActor
@Suite struct LocalDespesaTests {
    private func despesa() -> Despesa {
        Despesa(descricao: "Café", valor: d("8"), data: dia(2026, 11, 4), formaPagamento: .pix)
    }

    @Test func localIdaEVolta() {
        let despesa = despesa()
        let local = Local(latitude: -23.5505, longitude: -46.6333, nome: "Padaria")
        despesa.local = local
        #expect(despesa.local == local)
    }

    @Test func removerLimpaOsTresCampos() {
        let despesa = despesa()
        despesa.local = Local(latitude: 1, longitude: 2, nome: "X")
        despesa.local = nil
        #expect(despesa.latitude == nil)
        #expect(despesa.longitude == nil)
        #expect(despesa.nomeDoLocal == nil)
    }

    @Test func semLongitudeNaoHaLocal() {
        let despesa = despesa()
        despesa.latitude = -23.5
        #expect(despesa.local == nil)
    }
}
