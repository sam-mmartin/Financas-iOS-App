//
//  LembretesTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct LembretesTests {
    let calendario = calendarioSaoPaulo()

    @Test func umDiaAntesAsNove() {
        #expect(Lembretes.data(para: dia(2026, 12, 5), opcao: .umDiaAntes, calendario: calendario)
                == dia(2026, 12, 4, hora: 9))
    }

    @Test func noDiaAsNove() {
        #expect(Lembretes.data(para: dia(2026, 12, 5), opcao: .noDia, calendario: calendario)
                == dia(2026, 12, 5, hora: 9))
    }

    @Test func viradaDeMes() {
        #expect(Lembretes.padrao(para: dia(2026, 12, 1),
                                 agora: dia(2026, 11, 20),
                                 calendario: calendario)
                == dia(2026, 11, 30, hora: 9))
    }

    @Test(arguments: [Lembretes.Opcao.nenhum, .personalizado])
    func semDataAutomatica(opcao: Lembretes.Opcao) {
        #expect(Lembretes.data(para: dia(2026, 12, 5), opcao: opcao, calendario: calendario) == nil)
    }

    @Test func reconheceAOpcaoUsada() {
        let vencimento = dia(2026, 12, 5)
        #expect(Lembretes.opcao(de: nil, vencimento: vencimento, calendario: calendario) == .nenhum)
        #expect(Lembretes.opcao(de: dia(2026, 12, 4, hora: 9), vencimento: vencimento, calendario: calendario) == .umDiaAntes)
        #expect(Lembretes.opcao(de: dia(2026, 12, 5, hora: 9), vencimento: vencimento, calendario: calendario) == .noDia)
        #expect(Lembretes.opcao(de: dia(2026, 12, 3, hora: 18), vencimento: vencimento, calendario: calendario) == .personalizado)
    }

    @Test func agendaSoFuturosEmOrdemNoLimite() {
        func pendente(_ id: String, _ lembrete: Date) -> Lembretes.Pendente {
            Lembretes.Pendente(id: id, descricao: id, valor: 10, vencimento: lembrete, lembrete: lembrete)
        }
        let agora = dia(2026, 11, 10)
        let itens = [pendente("passado", dia(2026, 11, 1)),
                     pendente("depois", dia(2026, 11, 20)),
                     pendente("antes", dia(2026, 11, 15))]

        #expect(Lembretes.agenda(itens, agora: agora).map(\.id) == ["antes", "depois"])
        #expect(Lembretes.agenda(itens, agora: agora, limite: 1).map(\.id) == ["antes"])
    }

    @Test func padraoPulaHorariosQueJaPassaram() {
        let vencimento = dia(2026, 11, 7)
        // Uma semana antes: ainda dá para avisar na véspera.
        #expect(Lembretes.opcaoPadrao(para: vencimento, agora: dia(2026, 10, 31), calendario: calendario) == .umDiaAntes)
        // No dia, antes das 9h: avisa às 9h de hoje.
        #expect(Lembretes.opcaoPadrao(para: vencimento, agora: dia(2026, 11, 7, hora: 8), calendario: calendario) == .noDia)
        // No dia, depois das 9h: nenhum aviso possível.
        #expect(Lembretes.opcaoPadrao(para: vencimento, agora: dia(2026, 11, 7, hora: 15), calendario: calendario) == .nenhum)
        #expect(Lembretes.padrao(para: vencimento, agora: dia(2026, 11, 7, hora: 15), calendario: calendario) == nil)
    }
}
