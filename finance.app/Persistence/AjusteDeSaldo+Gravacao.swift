//
//  AjusteDeSaldo+Gravacao.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

extension AjusteDeSaldo {
    /// Lança a diferença entre o saldo real e o registrado até agora. Não salva o
    /// contexto: quem chama salva, como nos formulários. O saldo pode ser negativo
    /// (conta no cheque especial).
    @MainActor
    @discardableResult
    static func ajustar(_ conta: Conta,
                        para real: Decimal,
                        em contexto: ModelContext,
                        agora: Date = .now,
                        calendario: Calendar = .current) throws -> Lancamento {
        guard Arredondamento.temNoMaximoCentavos(real) else {
            throw Erro.casasDemais
        }
        
        let registrado = try SaldoMensalDaConta.saldoAgora(conta, agora: agora, em: contexto)
        let lancamento = lancamento(registrado: registrado, real: real)
        
        switch lancamento {
        case .nenhum:
            break
            
        case .receita(let valor):
            let receita = Receita(descricao: descricao,
                                  valor: valor,
                                  data: agora,
                                  origem: .outra,
                                  dataRecebimento: agora)
            receita.conta = conta
            contexto.insert(receita)
            
        case .despesa(let valor):
            Despesa.registrar(descricao: descricao,
                              valor: valor,
                              data: agora,
                              forma: .outro,
                              dataPagamento: agora,
                              conta: conta,
                              lembrete: .nenhum,
                              em: contexto,
                              agora: agora,
                              calendario: calendario)
        }
        
        return lancamento
    }
}
