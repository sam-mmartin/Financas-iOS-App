//
//  RascunhoReceita.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData

struct RascunhoReceita {
    var descricao: String
    var valor: Decimal?
    var data: Date
    var origem: OrigemReceita
    private(set) var recebida: Bool
    var dataRecebimento: Date
    var conta: Conta?

    private let ehNova: Bool
    private let calendario: Calendar
    /// A pessoa tocou no interruptor: a data não decide mais por ela.
    private var escolheuRecebimento = false

    init(receita: Receita?, dataInicial: Date = .now, agora: Date = .now, calendario: Calendar = .current) {
        descricao = receita?.descricao ?? ""
        valor = receita?.valor
        data = receita?.data ?? dataInicial
        origem = receita?.origem ?? .salario
        recebida = receita?.recebida ?? !Self.ehFutura(dataInicial, agora: agora, calendario: calendario)
        dataRecebimento = receita?.dataRecebimento ?? min(dataInicial, agora)
        conta = receita?.conta
        ehNova = receita == nil
        self.calendario = calendario
    }

    var podeSalvar: Bool {
        Validacao.lancamento(descricao: descricao, valor: valor)
    }
    
    var valorComCasasDemais: Bool {
        Validacao.casasDemais(valor)
    }

    mutating func definirRecebida(_ nova: Bool) {
        recebida = nova
        escolheuRecebimento = true
    }

    /// Receita nova: "Recebida em" acompanha a data (ou hoje, se ela for futura),
    /// e a data decide o interruptor enquanto a pessoa não tiver escolhido.
    mutating func acompanharData(agora: Date = .now) {
        guard ehNova else {
            return
        }

        dataRecebimento = min(data, agora)

        if !escolheuRecebimento {
            recebida = !Self.ehFutura(data, agora: agora, calendario: calendario)
        }
    }

    /// Futura é a data num dia depois de hoje. Comparar instantes erraria quando a
    /// data vem ao meio-dia (formulário aberto de outro mês) e ainda é de manhã.
    static func ehFutura(_ data: Date, agora: Date, calendario: Calendar) -> Bool {
        calendario.startOfDay(for: data) > agora
    }

    @discardableResult
    func salvar(editando receita: Receita?, em contexto: ModelContext) -> Receita? {
        guard podeSalvar, let valor, let texto = Busca.termo(descricao) else {
            return nil
        }

        let recebimento: Date? = recebida ? dataRecebimento : nil

        guard let receita else {
            let nova = Receita(descricao: texto,
                               valor: valor,
                               data: data,
                               origem: origem,
                               dataRecebimento: recebimento)
            nova.conta = conta
            contexto.insert(nova)

            return nova
        }

        receita.descricao = texto
        receita.valor = valor
        receita.data = data
        receita.origem = origem
        receita.dataRecebimento = recebimento
        receita.conta = conta

        return receita
    }
}
