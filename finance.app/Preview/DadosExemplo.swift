//
//  DadosExemplo.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI
import SwiftData

struct DadosExemplo: PreviewModifier {
    static func makeSharedContext() throws -> ModelContainer {
        let container = try Banco.emMemoria()
        let contexto = ModelContext(container)

        let moradia = Categoria(nome: "Moradia", icone: "house", orcamentoMensal: 1000)
        let contas = Categoria(nome: "Contas", icone: "bolt")
        contexto.insert(moradia)
        contexto.insert(contas)

        // Paga, com categoria e orçamento: barra quase cheia no Resumo.
        let aluguel = Despesa(descricao: "Aluguel", valor: 990, data: .now,
                              formaPagamento: .pix, categoria: moradia)
        aluguel.marcarComoPaga()
        contexto.insert(aluguel)
        
        let recorrenciaAluguel = Recorrencia(descricao: "Aluguel", valor: 990, formaPagamento: .pix,
                                             diaDoMes: 5, inicio: .now, categoria: moradia)
        contexto.insert(recorrenciaAluguel)
        aluguel.recorrencia = recorrenciaAluguel

        // A pagar, sem categoria: linha "Sem categoria".
        contexto.insert(Despesa(descricao: "Empréstimo", valor: 1426, data: .now,
                                formaPagamento: .debito))

        // Categoria sem orçamento.
        contexto.insert(Despesa(descricao: "Internet",
                                valor: Decimal(string: "109.90", locale: Locale(identifier: "en_US_POSIX"))!,
                                data: .now, formaPagamento: .pix, categoria: contas))

        // Com local: ícone de pin na lista.
        let padaria = Despesa(descricao: "Padaria", valor: Decimal(string: "18.50", locale: Locale(identifier: "en_US_POSIX"))!,
                              data: .now, formaPagamento: .debito)
        padaria.local = Local(latitude: -23.5505, longitude: -46.6333, nome: "Padaria do bairro")
        contexto.insert(padaria)

        // Uma receita recebida e uma a receber.
        contexto.insert(Receita(descricao: "Salário", valor: 7300, data: .now,
                                origem: .salario, dataRecebimento: .now))
        contexto.insert(Receita(descricao: "Creche", valor: 720, data: .now,
                                origem: .auxilio))

        try contexto.save()
        return container
    }

    func body(content: Content, context: ModelContainer) -> some View {
        content.modelContainer(context)
    }
}

extension PreviewTrait where T == Preview.ViewTraits {
    @MainActor static var dadosExemplo: Self {
        .modifier(DadosExemplo())
    }
}
