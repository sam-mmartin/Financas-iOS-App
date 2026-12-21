//
//  AdicionarDespesaIntent.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import AppIntents
import SwiftData

struct AdicionarDespesaIntent: AppIntent {
    static let title: LocalizedStringResource = "Adicionar despesa"
    static let description = IntentDescription("Registra uma despesa com o lembrete padrão (1 dia antes, às 9h), que só avisa enquanto ela estiver a pagar.")
    
    @Parameter(title: "Descrição", requestValueDialog: "Com o que foi a despesa?")
    var descricao: String
    
    @Parameter(title: "Valor", requestValueDialog: "Qual o valor?")
    var valor: Double
    
    @Parameter(title: "Forma de pagamento", default: .pix)
    var forma: FormaPagamento
    
    @Parameter(title: "Conta")
    var conta: ContaEntity?
    
    @Parameter(title: "Categoria")
    var categoria: CategoriaEntity?
    
    @Parameter(title: "Data")
    var data: Date?
    
    @Parameter(title: "Já foi paga", default: false)
    var paga: Bool
    
    static var parameterSummary: some ParameterSummary {
        Summary("Adicionar \(\.$descricao) de \(\.$valor)") {
            \.$forma
            \.$conta
            \.$categoria
            \.$data
            \.$paga
        }
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let texto = descricao.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texto.isEmpty else {
            throw $descricao.needsValueError("Com o que foi a despesa?")
        }
        
        guard let quantia = Arredondamento.reais(valor) else {
            throw $valor.needsValueError("Esse valor não parece certo. Qual o valor?")
        }
        
        guard quantia > 0 else {
            throw $valor.needsValueError("O valor precisa ser maior que zero. Qual o valor?")
        }
        
        let contexto = try Banco.compartilhado.mainContext
        try Self.gravar(descricao: texto,
                        valor: quantia,
                        data: data ?? .now,
                        forma: forma,
                        categoriaID: categoria?.id,
                        contaID: conta?.id,
                        paga: paga,
                        em: contexto)
        
        await Sincronizador.compartilhado.sincronizarAgora(contexto: contexto)
        
        return .result(dialog: "Despesa \(texto) de \(quantia.formatted(.reais)) registrada")
    }
    
    /// Com conta escolhida, a despesa sai dela; sem conta, fica sem conta. A forma
    /// de pagamento é a escolhida, independente da conta.
    @MainActor
    @discardableResult
    static func gravar(descricao: String, valor: Decimal, data: Date, forma: FormaPagamento, categoriaID: UUID?, contaID: UUID? = nil, paga: Bool, em contexto: ModelContext, calendario: Calendar = .current, agora: Date = .now) throws -> Despesa {
        var categoria: Categoria?
        
        if let categoriaID {
            let descritor = FetchDescriptor<Categoria>(predicate: #Predicate {
                $0.id == categoriaID
            })
            categoria = try contexto.fetch(descritor).first
        }
        
        var conta: Conta?
        
        if let contaID {
            let descritor = FetchDescriptor<Conta>(predicate: #Predicate {
                $0.id == contaID
            })
            conta = try contexto.fetch(descritor).first
        }
        
        let despesa = Despesa.registrar(descricao: descricao,
                                        valor: valor,
                                        data: data,
                                        forma: forma,
                                        dataPagamento: paga ? min(data, agora) : nil,
                                        categoria: categoria,
                                        conta: conta,
                                        em: contexto,
                                        agora: agora,
                                        calendario: calendario)
        
        try contexto.save()
        
        return despesa
    }
}
