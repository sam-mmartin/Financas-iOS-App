//
//  ImportacaoViagem+Previa.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//

import Foundation
import SwiftData
import ContratoViagemFinancas

/// A revisão de um arquivo do travel-manager antes de gravar.
///
/// Supõe um pacote já validado. O caminho do app é `LeituraPacoteViagem.ler`, que
/// passa por `PacoteDespesasViagem.decodificar` e recusa descrição vazia, valor fora
/// das regras e coordenada fora da faixa. Um pacote montado em memória (o `init`
/// dele é público) precisa passar por `validar()` antes de chegar aqui.
struct PreviaImportacaoViagem {
    enum Situacao: Equatable {
        case nova
        case jaImportada
    }
    
    struct Linha: Identifiable {
        let item: PacoteDespesasViagem.Item
        let valor: Decimal
        let situacao: Situacao
        
        var id: UUID {
            item.id
        }
    }
    
    let pacote: PacoteDespesasViagem
    let linhas: [Linha]
    
    var novas: [Linha] {
        linhas.filter {
            $0.situacao == .nova
        }
    }
    
    var quantasJaImportadas: Int {
        linhas.count - novas.count
    }
    
    var codigosDasNovas: [String] {
        var vistos = Set<String>()
        return novas.map(\.item.categoria).filter {
            vistos.insert($0).inserted
        }
    }
    
    @MainActor
    init(_ pacote: PacoteDespesasViagem, em contexto: ModelContext) throws {
        assert((try? pacote.validar()) != nil, "PreviaImportacaoViagem recebeu um pacote que não passou na validação do contrato.")
        
        let gravados = try Self.idsJaGravados(pacote.despesas.map(\.id),
                                              em: contexto)
        
        self.pacote = pacote
        linhas = pacote.despesas.map { item in
            Linha(item: item,
                  valor: PacoteDespesasViagem.valorDecimal(item.valor) ?? 0,
                  situacao: gravados.contains(item.id) ? .jaImportada : .nova)
        }
    }
    
    @MainActor
    static func idsJaGravados(_ ids: [UUID], em contexto: ModelContext) throws -> Set<UUID> {
        guard !ids.isEmpty else {
            return []
        }
        
        let descritor = FetchDescriptor<Despesa>(predicate: #Predicate {
            ids.contains($0.id)
        })
        return Set(try contexto.fetch(descritor).map(\.id))
    }
}

extension PreviaImportacaoViagem {
    @MainActor
    @discardableResult
    func gravar(opcoes: OpcoesImportacaoViagem, selecionados: Set<UUID>, conta: Conta? = nil, em contexto: ModelContext, agora: Date = .now, calendario: Calendar = .current) throws -> Int {
        try contexto.gravarEmLote {
            let jaGravados = try Self.idsJaGravados(novas.map(\.id), em: contexto)
            var categorias = try CategoriasPorNome(contexto: contexto)
            var criadas = 0
            
            for linha in novas where selecionados.contains(linha.id) && !jaGravados.contains(linha.id) && linha.valor > 0 {
                let item = linha.item
                let categoria = categorias.obter(opcoes.categoria(para: item.categoria)) {
                    Categoria(nome: $0,
                              icone: MapaCategorias.icone(paraNovaCategoria: $0))
                }
                
                let despesa = Despesa.registrar(descricao: opcoes.descricao(de: item,
                                                                            viagem: pacote.viagem),
                                                valor: linha.valor,
                                                data: item.data,
                                                forma: opcoes.forma,
                                                dataPagamento: opcoes.pagas ? min(item.data, agora) : nil,
                                                categoria: categoria,
                                                conta: conta,
                                                local: item.local.map {
                    Local(latitude: $0.latitude,
                          longitude: $0.longitude,
                          nome: $0.nome.flatMap(Busca.termo))
                },
                                                lembrete: opcoes.pagas ? .nenhum : .padrao,
                                                em: contexto,
                                                agora: agora,
                                                calendario: calendario)
                
                despesa.id = item.id
                criadas += 1
            }
            
            return criadas
        }
    }
}
