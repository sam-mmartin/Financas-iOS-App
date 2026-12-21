//
//  Backup+Modelos.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import SwiftData

extension Backup {
    /// Fotografa o banco em tipos de valor. Roda no MainActor, porque os modelos
    /// estão isolados nele, e só copia campos: é rápido. O trabalho pesado
    /// (gerar o JSON e gravar o arquivo) acontece depois, fora do main thread.
    ///
    /// A ordem vem pronta do banco (data ou nome, e o id no empate), sem sort em
    /// memória: duas exportações do mesmo banco dão o mesmo texto.
    @MainActor
    init(de contexto: ModelContext, geradaEm: Date = .now) throws {
        let categorias = try contexto.fetch(FetchDescriptor<Categoria>(sortBy: Self.ordemCategorias))
        let contas = try contexto.fetch(FetchDescriptor<Conta>(sortBy: Self.ordemContas))
        let recorrencias = try contexto.fetch(FetchDescriptor<Recorrencia>(sortBy: Self.ordemRecorrencias))
        let despesas = try contexto.fetch(Despesa.descritor(ordem: Despesa.cronologica))
        let receitas = try contexto.fetch(FetchDescriptor<Receita>(sortBy: Receita.cronologica))
        let transferencias = try contexto.fetch(FetchDescriptor<Transferencia>(sortBy: Self.ordemTransferencias))
        
        self.init(geradaEm: geradaEm,
                  categorias: categorias.map { CategoriaSalva($0) },
                  contas: contas.map { ContaSalva($0) },
                  recorrencias: recorrencias.map { RecorrenciaSalva($0) },
                  despesas: despesas.map { DespesaSalva($0) },
                  receitas: receitas.map { ReceitaSalva($0) },
                  transferencias: transferencias.map { TransferenciaSalva($0) })
    }
    
    static var ordemCategorias: [SortDescriptor<Categoria>] {
        [SortDescriptor(\.nome), SortDescriptor(\.id)]
    }
    
    static var ordemContas: [SortDescriptor<Conta>] {
        [SortDescriptor(\.nome), SortDescriptor(\.tipoRaw), SortDescriptor(\.id)]
    }
    
    static var ordemRecorrencias: [SortDescriptor<Recorrencia>] {
        [SortDescriptor(\.descricao), SortDescriptor(\.id)]
    }
    
    static var ordemTransferencias: [SortDescriptor<Transferencia>] {
        [SortDescriptor(\.data), SortDescriptor(\.id)]
    }
    
    /// Grava a cópia num banco sem lançamentos, recorrências nem transferências
    /// (`ConteudoDoBanco`). Tudo ou nada e fora do desfazer, pelo `gravarEmLote`.
    /// Preserva os ids e religa as relações por eles. Categoria com o mesmo nome é
    /// reaproveitada; conta com o mesmo nome e o mesmo tipo também, mantendo o saldo
    /// inicial que já está no app. As transferências seguem as contas religadas.
    @MainActor
    @discardableResult
    func gravar(em contexto: ModelContext) throws -> (despesas: Int, receitas: Int, transferencias: Int) {
        guard try ConteudoDoBanco.ler(contexto).aceitaImportacao else {
            throw Erro.bancoNaoVazio
        }
        
        try validar()
        
        return try contexto.gravarEmLote {
            let categoriaPorId = try religarCategorias(em: contexto)
            let contaPorId = try religarContas(em: contexto)
            var recorrenciaPorId: [UUID: Recorrencia] = [:]
            var transferenciasGravadas = 0
            
            for salva in recorrencias {
                let nova = Recorrencia(descricao: salva.descricao,
                                       valor: salva.valor.decimal,
                                       formaPagamento: .outro,
                                       diaDoMes: salva.diaDoMes,
                                       inicio: salva.inicio,
                                       categoria: salva.categoria.flatMap { categoriaPorId[$0] })
                nova.id = salva.id
                nova.formaPagamentoRaw = salva.formaPagamento     // como veio, mesmo desconhecida
                nova.fim = salva.fim
                nova.ultimoMesGerado = salva.ultimoMesGerado
                nova.conta = salva.conta.flatMap { contaPorId[$0] }
                contexto.insert(nova)
                recorrenciaPorId[salva.id] = nova
            }
            
            for salva in despesas {
                let nova = Despesa.registrar(descricao: salva.descricao,
                                             valor: salva.valor.decimal,
                                             data: salva.data,
                                             forma: .outro,
                                             dataPagamento: salva.dataPagamento,
                                             categoria: salva.categoria.flatMap { categoriaPorId[$0] },
                                             conta: salva.conta.flatMap { contaPorId[$0] },
                                             local: salva.local,
                                             recorrencia: salva.recorrencia.flatMap { recorrenciaPorId[$0] },
                                             lembrete: salva.lembrete.map { .em($0) } ?? .nenhum,
                                             em: contexto)
                nova.id = salva.id
                nova.formaPagamentoRaw = salva.formaPagamento
            }
            
            for salva in receitas {
                let nova = Receita(descricao: salva.descricao,
                                   valor: salva.valor.decimal,
                                   data: salva.data,
                                   origem: .outra,
                                   dataRecebimento: salva.dataRecebimento)
                nova.id = salva.id
                nova.origemRaw = salva.origem
                nova.conta = salva.conta.flatMap { contaPorId[$0] }
                contexto.insert(nova)
            }
            
            for salva in transferencias {
                // A validação garante as duas contas no arquivo. Duas contas do
                // arquivo que caem na mesma conta do app (mesmo nome e tipo) dariam
                // uma transferência dela para ela mesma: essa não entra.
                guard let origem = contaPorId[salva.origem],
                      let destino = contaPorId[salva.destino],
                      origem.id != destino.id else {
                    continue
                }
                
                contexto.insert(Transferencia(id: salva.id,
                                              data: salva.data,
                                              valor: salva.valor.decimal,
                                              origemID: origem.id,
                                              destinoID: destino.id,
                                              observacao: salva.observacao))
                transferenciasGravadas += 1
            }
            
            return (despesas.count, receitas.count, transferenciasGravadas)
        }
    }
    
    /// Se o backup de agora poderia ser importado de volta. Todas as gravações já
    /// seguem as regras, então isto é uma rede de segurança: aponta um dado fora das
    /// regras na tela de Dados, em vez de ele aparecer só na hora de restaurar.
    /// `nil` quando está tudo certo.
    @MainActor
    static func problemaParaRestaurar(em contexto: ModelContext) -> String? {
        do {
            try Backup(de: contexto).validar()
            return nil
        } catch {
            return error.localizedDescription
        }
    }
    
    /// Categoria com o mesmo nome é reaproveitada; a nova fica com o id do arquivo,
    /// se ele estiver livre.
    @MainActor
    private func religarCategorias(em contexto: ModelContext) throws -> [UUID: Categoria] {
        var porNome = try CategoriasPorNome(contexto: contexto)
        var categoriaPorId: [UUID: Categoria] = [:]
        let idsEmUso = Set(try contexto.fetch(FetchDescriptor<Categoria>()).map(\.id))
        
        for salva in categorias {
            categoriaPorId[salva.id] = porNome.obter(salva.nome) { nome in
                let nova = Categoria(nome: nome,
                                     icone: salva.icone,
                                     orcamentoMensal: salva.orcamentoMensal?.decimal)
                
                if !idsEmUso.contains(salva.id) {
                    nova.id = salva.id
                }
                
                return nova
            }
        }
        
        return categoriaPorId
    }
    
    /// Conta com o mesmo nome (pela regra das categorias) e o mesmo tipo é
    /// reaproveitada, com o saldo inicial que já está no app. A nova fica com o id
    /// do arquivo, se ele estiver livre, e com o tipo como veio.
    @MainActor
    private func religarContas(em contexto: ModelContext) throws -> [UUID: Conta] {
        let existentes = try contexto.fetch(FetchDescriptor<Conta>())
        let idsEmUso = Set(existentes.map(\.id))
        var porChave = Dictionary(existentes.map { (Self.chave(nome: $0.nome, tipo: $0.tipoRaw), $0) },
                                  uniquingKeysWith: { primeira, _ in primeira })
        var contaPorId: [UUID: Conta] = [:]
        
        for salva in contas {
            let chave = Self.chave(nome: salva.nome, tipo: salva.tipo)
            
            if let existente = porChave[chave] {
                contaPorId[salva.id] = existente
                continue
            }
            
            let nova = Conta(nome: salva.nome.trimmingCharacters(in: .whitespacesAndNewlines),
                             tipo: .outra,
                             saldoInicial: salva.saldoInicial.decimal)
            nova.tipoRaw = salva.tipo                           // como veio, mesmo desconhecido
            
            if !idsEmUso.contains(salva.id) {
                nova.id = salva.id
            }
            
            contexto.insert(nova)
            porChave[chave] = nova
            contaPorId[salva.id] = nova
        }
        
        return contaPorId
    }
    
    private static func chave(nome: String, tipo: String) -> String {
        NomeCategoria.chave(nome) + "|" + tipo
    }
}

// MARK: - Conversores
// Usados pela leitura de uma vez (`init(de:)`) e pela leitura em lotes
// (`lerEmPartes`): um lugar só para cada campo.

extension Backup.CategoriaSalva {
    @MainActor
    init(_ categoria: Categoria) {
        self.init(id: categoria.id,
                  nome: categoria.nome,
                  icone: categoria.icone,
                  orcamentoMensal: categoria.orcamentoMensal.map(ValorSalvo.init))
    }
}

extension Backup.ContaSalva {
    @MainActor
    init(_ conta: Conta) {
        self.init(id: conta.id,
                  nome: conta.nome,
                  tipo: conta.tipoRaw,
                  saldoInicial: ValorSalvo(conta.saldoInicial))
    }
}

extension Backup.RecorrenciaSalva {
    @MainActor
    init(_ recorrencia: Recorrencia) {
        self.init(id: recorrencia.id,
                  descricao: recorrencia.descricao,
                  valor: ValorSalvo(recorrencia.valor),
                  formaPagamento: recorrencia.formaPagamentoRaw,
                  diaDoMes: recorrencia.diaDoMes,
                  inicio: recorrencia.inicio,
                  fim: recorrencia.fim,
                  ultimoMesGerado: recorrencia.ultimoMesGerado,
                  categoria: recorrencia.categoria?.id,
                  conta: recorrencia.conta?.id)
    }
}

extension Backup.DespesaSalva {
    @MainActor
    init(_ despesa: Despesa) {
        self.init(id: despesa.id,
                  descricao: despesa.descricao,
                  valor: ValorSalvo(despesa.valor),
                  data: despesa.data,
                  formaPagamento: despesa.formaPagamentoRaw,
                  dataPagamento: despesa.dataPagamento,
                  lembrete: despesa.lembrete,
                  local: despesa.local,
                  categoria: despesa.categoria?.id,
                  recorrencia: despesa.recorrencia?.id,
                  conta: despesa.conta?.id)
    }
}

extension Backup.ReceitaSalva {
    @MainActor
    init(_ receita: Receita) {
        self.init(id: receita.id,
                  descricao: receita.descricao,
                  valor: ValorSalvo(receita.valor),
                  data: receita.data,
                  origem: receita.origemRaw,
                  dataRecebimento: receita.dataRecebimento,
                  conta: receita.conta?.id)
    }
}

extension Backup.TransferenciaSalva {
    @MainActor
    init(_ transferencia: Transferencia) {
        self.init(id: transferencia.id,
                  data: transferencia.data,
                  valor: ValorSalvo(transferencia.valor),
                  origem: transferencia.origemID,
                  destino: transferencia.destinoID,
                  observacao: transferencia.observacao)
    }
}
