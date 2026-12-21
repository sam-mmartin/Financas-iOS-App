//
//  MesTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct MesTests {
    let calendario = calendarioSaoPaulo()

    private func mes(_ ano: Int, _ numero: Int) -> Mes {
        Mes(contendo: dia(ano, numero, 15), calendario: calendario)
    }

    // MARK: - Intervalo

    @Test func intervaloMeioAberto() {
        let marco = mes(2026, 3)

        #expect(marco.inicio == dia(2026, 3, 1, hora: 0))
        #expect(marco.fim == dia(2026, 4, 1, hora: 0))
        #expect(marco.contem(dia(2026, 3, 1, hora: 0)))                 // o início entra
        #expect(marco.contem(dia(2026, 3, 31, hora: 23, minuto: 59)))
        #expect(!marco.contem(dia(2026, 4, 1, hora: 0)))                // o fim não entra
        #expect(!marco.contem(dia(2026, 2, 28, hora: 23, minuto: 59)))
    }

    @Test func viradaDeAno() {
        #expect(mes(2026, 12).seguinte == mes(2027, 1))
        #expect(mes(2027, 1).anterior == mes(2026, 12))
    }

    @Test func fevereiroBissexto() {
        let fevereiro = mes(2028, 2)

        #expect(fevereiro.contem(dia(2028, 2, 29)))
        #expect(fevereiro.fim == dia(2028, 3, 1, hora: 0))
    }

    // MARK: - Data sugerida

    @Test func dataSugeridaEhHojeNoMesCorrenteEOMeioDiaDoDiaUmNosOutros() {
        let hoje = dia(2026, 11, 9)
        
        #expect(mes(2026, 11).dataSugerida(hoje: hoje) == hoje)
        #expect(mes(2026, 10).dataSugerida(hoje: hoje) == dia(2026, 10, 1))
        #expect(mes(2026, 12).dataSugerida(hoje: hoje) == dia(2026, 12, 1))
    }
    
    @Test func referenciaEhOMeioDiaDoDiaUm() {
        #expect(mes(2026, 11).referencia == dia(2026, 11, 1))
    }

    // MARK: - Ao voltar para o app

    @Test func quemEstavaNoMesCorrenteAcompanhaAVirada() {
        let novembro = mes(2026, 11)
        let dezembro = mes(2026, 12)
        #expect(Mes.aoVoltar(exibido: novembro, correnteAntes: novembro, correnteAgora: dezembro) == dezembro)
    }

    @Test func quemNavegouParaOutroMesContinuaNele() {
        let agosto = mes(2026, 8)
        #expect(Mes.aoVoltar(exibido: agosto, correnteAntes: mes(2026, 11), correnteAgora: mes(2026, 12)) == agosto)
    }

    @Test func semViradaNadaMuda() {
        let novembro = mes(2026, 11)
        #expect(Mes.aoVoltar(exibido: novembro, correnteAntes: novembro, correnteAgora: novembro) == novembro)
    }
}
