//
//  IdDeLancamentoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct IdDeLancamentoTests {
    let aluguel = UUID(uuidString: "8E1B6C4A-2F3D-4B7E-9A10-1C2D3E4F5A6B")!
    let calendario = calendarioSaoPaulo()
    
    private func id(_ recorrencia: UUID, _ ano: Int, _ mes: Int) -> UUID {
        IdDeLancamento.daRecorrencia(recorrencia,
                                     em: Mes(contendo: dia(ano, mes, 15), calendario: calendario),
                                     calendario: calendario)
    }
    
    /// O valor é fixo de propósito: se a conta mudar, os aparelhos deixam de concordar.
    @Test func valorNaoMudaEntreVersoesDoApp() {
        #expect(id(aluguel, 2026, 12).uuidString == "4BD1B5D2-EFCB-8863-9D18-8490348E0354")
    }
    
    @Test func outroMesOuOutraRecorrenciaDaOutroId() {
        #expect(id(aluguel, 2026, 12) != id(aluguel, 2027, 1))
        #expect(id(aluguel, 2026, 12) != id(aluguel, 2027, 12))
        #expect(id(aluguel, 2026, 12) != id(UUID(), 2026, 12))
    }
    
    @Test func outroFusoDaOMesmoId() throws {
        var oeste = Calendar(identifier: .gregorian)
        oeste.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let dezembro = Mes(contendo: dia(2026, 12, 15), calendario: oeste)
        
        #expect(IdDeLancamento.daRecorrencia(aluguel, em: dezembro, calendario: oeste) == id(aluguel, 2026, 12))
    }
}
