//
//  RascunhoTransferencia.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData

/// O formulário da transferência, sem tela: as regras e a gravação.
/// Não salva o contexto; a tela salva depois, como nos outros formulários.
struct RascunhoTransferencia {
    var origem: Conta?
    var destino: Conta?
    var valor: Decimal?
    var data: Date
    var observacao = ""
    private(set) var editando: Transferencia?
    
    enum Erro: Error, Equatable {
        case invalida(String)
    }
    
    init(agora: Date = .now) {
        data = agora
    }
    
    /// Uma transferência gravada, com as contas achadas pelo id.
    init(editando transferencia: Transferencia, contas: [Conta]) {
        origem = contas.first { $0.id == transferencia.origemID }
        destino = contas.first { $0.id == transferencia.destinoID }
        valor = transferencia.valor
        data = transferencia.data
        observacao = transferencia.observacao
        editando = transferencia
    }
    
    var ehNova: Bool {
        editando == nil
    }
    
    /// Na edição, acha as contas pelo id quando a tela já tem a lista (a `@Query`
    /// não existe ainda no `init` da view).
    mutating func acharContas(_ contas: [Conta]) {
        guard let editando else {
            return
        }
        
        if origem == nil {
            origem = contas.first { $0.id == editando.origemID }
        }
        
        if destino == nil {
            destino = contas.first { $0.id == editando.destinoID }
        }
    }
    
    mutating func inverter() {
        swap(&origem, &destino)
    }
    
    /// O que impede salvar, na ordem do formulário. `nil` quando pode salvar.
    func problema(agora: Date = .now, calendario: Calendar = .current) -> String? {
        guard let origem else {
            return "Escolha de qual conta o dinheiro saiu."
        }
        
        guard let destino else {
            return "Escolha para qual conta o dinheiro foi."
        }
        
        guard origem.id != destino.id else {
            return "A origem e o destino precisam ser contas diferentes."
        }
        
        guard let valor, valor > 0 else {
            return "Informe um valor maior que zero."
        }
        
        guard Arredondamento.temNoMaximoCentavos(valor) else {
            return "Use no máximo duas casas decimais (os centavos)."
        }
        
        guard calendario.startOfDay(for: data) <= calendario.startOfDay(for: agora) else {
            return "A transferência precisa já ter acontecido: escolha hoje ou um dia anterior."
        }
        
        return nil
    }
    
    func podeSalvar(agora: Date = .now, calendario: Calendar = .current) -> Bool {
        problema(agora: agora, calendario: calendario) == nil
    }
    
    /// Cria a transferência ou atualiza a que está sendo editada.
    @discardableResult
    func salvar(em contexto: ModelContext, agora: Date = .now, calendario: Calendar = .current) throws -> Transferencia {
        if let problema = problema(agora: agora, calendario: calendario) {
            throw Erro.invalida(problema)
        }
        
        guard let origem, let destino, let valor else {
            throw Erro.invalida("Transferência incompleta.")
        }
        
        let texto = observacao.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let editando {
            editando.origemID = origem.id
            editando.destinoID = destino.id
            editando.valor = valor
            editando.data = data
            editando.observacao = texto
            return editando
        }
        
        let nova = Transferencia(data: data, valor: valor,
                                 origemID: origem.id, destinoID: destino.id,
                                 observacao: texto)
        contexto.insert(nova)
        return nova
    }
}
