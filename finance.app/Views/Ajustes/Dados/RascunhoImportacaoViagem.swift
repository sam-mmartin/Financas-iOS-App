//
//  RascunhoImportacaoViagem.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import SwiftData

/// As escolhas da tela de revisão, a validação e o importar, fora da view.
struct RascunhoImportacaoViagem {
    let previa: PreviaImportacaoViagem
    var opcoes = OpcoesImportacaoViagem()
    /// Para onde vão as despesas importadas. Fica no rascunho, e não nas opções,
    /// porque é um modelo do banco.
    var conta: Conta?
    /// Só ids de despesas novas. Começa com todas marcadas.
    private(set) var selecionados: Set<UUID>
    
    init(previa: PreviaImportacaoViagem) {
        self.previa = previa
        selecionados = Set(previa.novas.map(\.id))
    }
    
    // MARK: - Seleção
    
    var podeImportar: Bool { !selecionados.isEmpty }
    
    var totalSelecionado: Decimal {
        previa.novas
            .filter { selecionados.contains($0.id) }
            .reduce(Decimal.zero) { $0 + $1.valor }
    }
    
    func selecionada(_ id: UUID) -> Bool {
        selecionados.contains(id)
    }
    
    /// Despesas já importadas não podem ser marcadas.
    mutating func alternar(_ id: UUID) {
        guard previa.novas.contains(where: { $0.id == id }) else { return }
        
        if !selecionados.insert(id).inserted {
            selecionados.remove(id)
        }
    }
    
    mutating func marcarTodas(_ marcar: Bool) {
        selecionados = marcar ? Set(previa.novas.map(\.id)) : []
    }
    
    // MARK: - Categorias
    
    mutating func definirCategoria(_ nome: String, para codigo: String) {
        opcoes.categorias[codigo] = nome
    }
    
    /// As opções do seletor de uma categoria de origem: as categorias que já
    /// existem e a escolhida, se ela ainda não existir. Sem repetir pela chave do
    /// nome (a mesma regra do `CategoriasPorNome`), em ordem alfabética.
    func opcoesDeCategoria(para codigo: String, existentes: [String]) -> [String] {
        var vistas = Set<String>()
        
        return (existentes + [MapaCategorias.nome(para: codigo), opcoes.categoria(para: codigo)])
            .filter { vistas.insert(NomeCategoria.chave($0)).inserted }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
    
    /// A escolha com a grafia da categoria que já existe ("viagem"), para o
    /// seletor achar a opção. Sem categoria parecida, a própria escolha.
    func categoriaEscolhida(para codigo: String, existentes: [String]) -> String {
        let nome = opcoes.categoria(para: codigo)
        let chave = NomeCategoria.chave(nome)
        return existentes.first { NomeCategoria.chave($0) == chave } ?? nome
    }
    
    /// A categoria ainda não existe e será criada ao importar.
    func seraCriada(_ nome: String, existentes: [String]) -> Bool {
        let chave = NomeCategoria.chave(nome)
        return !existentes.contains { NomeCategoria.chave($0) == chave }
    }
    
    // MARK: - Importar
    
    /// Despesas a pagar ganham lembrete: a tela pede a permissão de notificação.
    var vaiAvisar: Bool { podeImportar && !opcoes.pagas }
    
    @MainActor
    @discardableResult
    func importar(em contexto: ModelContext,
                  agora: Date = .now,
                  calendario: Calendar = .current) throws -> Int {
        try previa.gravar(opcoes: opcoes, selecionados: selecionados, conta: conta,
                          em: contexto, agora: agora, calendario: calendario)
    }
}
