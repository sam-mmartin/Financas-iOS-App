//
//  Backup+JSON.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation

nonisolated extension Backup {
    enum Erro: Error, Equatable {
        case arquivoInvalido
        case versaoMaisNova(Int)
        case idRepetido(String)
        case referenciaQuebrada(String)
        case bancoNaoVazio
        case campoInvalido(String)
    }
    
    /// ISO 8601 em UTC com milissegundos: legível e sem perder o horário dos lembretes.
    static let formatoData = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    
    /// JSON legível e estável: as chaves em ordem alfabética fazem duas exportações
    /// dos mesmos dados darem o mesmo texto.
    static func codificar(_ copia: Backup) throws -> Data {
        let codificador = JSONEncoder()
        codificador.outputFormatting = [.prettyPrinted, .sortedKeys]
        codificador.dateEncodingStrategy = .custom { data, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(data.formatted(formatoData))
        }
        
        return try codificador.encode(copia)
    }
    
    /// Lê, confere a versão e valida antes de devolver: um arquivo com problema
    /// é recusado inteiro, nunca lido pela metade.
    static func decodificar(_ dados: Data) throws -> Backup {
        let decodificador = JSONDecoder()
        decodificador.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let texto = try container.decode(String.self)
            
            do {
                return try formatoData.parse(texto)
            } catch {
                throw DecodingError.dataCorruptedError(in: container,
                                                       debugDescription: "Data inválida: \(texto)")
            }
        }
        
        let copia: Backup
        
        do {
            copia = try decodificador.decode(Backup.self, from: dados)
        } catch let erro as Erro {
            throw erro
        } catch {
            throw Erro.arquivoInvalido
        }
        
        try copia.validar()
        return copia
    }
    
    /// Ids únicos, referências que fecham e campos dentro das regras dos formulários.
    func validar() throws {
        try Self.exigirUnicos(categorias.map(\.id), "categoria")
        try Self.exigirUnicos(contas.map(\.id), "conta")
        try Self.exigirUnicos(recorrencias.map(\.id), "recorrência")
        try Self.exigirUnicos(despesas.map(\.id), "despesa")
        try Self.exigirUnicos(receitas.map(\.id), "receita")
        try Self.exigirUnicos(transferencias.map(\.id), "transferência")
        
        let idsCategorias = Set(categorias.map(\.id))
        let idsContas = Set(contas.map(\.id))
        let idsRecorrencias = Set(recorrencias.map(\.id))
        
        for categoria in categorias {
            try Self.exigir(Busca.termo(categoria.nome) != nil
                            && Validacao.orcamento(categoria.orcamentoMensal?.decimal),
                            "categoria “\(categoria.nome)”")
        }
        
        for conta in contas {
            // O saldo inicial pode ser zero ou negativo: só não pode passar dos centavos.
            try Self.exigir(Busca.termo(conta.nome) != nil
                            && Arredondamento.temNoMaximoCentavos(conta.saldoInicial.decimal),
                            "conta “\(conta.nome)”")
        }
        
        for recorrencia in recorrencias {
            let item = "recorrência “\(recorrencia.descricao)”"
            
            if let categoria = recorrencia.categoria, !idsCategorias.contains(categoria) {
                throw Erro.referenciaQuebrada(item)
            }
            
            if let conta = recorrencia.conta, !idsContas.contains(conta) {
                throw Erro.referenciaQuebrada(item)
            }
            
            try Self.exigir(Validacao.lancamento(descricao: recorrencia.descricao,
                                                 valor: recorrencia.valor.decimal)
                            && (1...31).contains(recorrencia.diaDoMes), item)
        }
        
        for despesa in despesas {
            let item = "despesa “\(despesa.descricao)”"
            
            if let categoria = despesa.categoria, !idsCategorias.contains(categoria) {
                throw Erro.referenciaQuebrada(item)
            }
            
            if let recorrencia = despesa.recorrencia, !idsRecorrencias.contains(recorrencia) {
                throw Erro.referenciaQuebrada(item)
            }
            
            if let conta = despesa.conta, !idsContas.contains(conta) {
                throw Erro.referenciaQuebrada(item)
            }
            
            let localValido = despesa.local.map {
                (-90...90).contains($0.latitude) && (-180...180).contains($0.longitude)
            } ?? true
            
            try Self.exigir(Validacao.lancamento(descricao: despesa.descricao,
                                                 valor: despesa.valor.decimal)
                            && localValido, item)
        }
        
        for receita in receitas {
            let item = "receita “\(receita.descricao)”"
            
            if let conta = receita.conta, !idsContas.contains(conta) {
                throw Erro.referenciaQuebrada(item)
            }
            
            try Self.exigir(Validacao.lancamento(descricao: receita.descricao,
                                                 valor: receita.valor.decimal), item)
        }
        
        for transferencia in transferencias {
            let item = "transferência de \(transferencia.valor.decimal)"
            
            guard idsContas.contains(transferencia.origem),
                  idsContas.contains(transferencia.destino) else {
                throw Erro.referenciaQuebrada(item)
            }
            
            try Self.exigir(transferencia.origem != transferencia.destino
                            && Validacao.valorValido(transferencia.valor.decimal), item)
        }
    }
    
    private static func exigir(_ condicao: Bool, _ item: String) throws {
        guard condicao else {
            throw Erro.campoInvalido(item)
        }
    }
    
    private static func exigirUnicos(_ ids: [UUID], _ tipo: String) throws {
        guard Set(ids).count == ids.count else {
            throw Erro.idRepetido(tipo)
        }
    }
}

nonisolated extension Backup.Erro: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .arquivoInvalido:
            "O arquivo não é um backup do app, ou está danificado."
        case .versaoMaisNova(let versao):
            "O backup é da versão \(versao), mais nova que este app. Atualize o app antes de importar."
        case .idRepetido(let tipo):
            "O backup tem dois itens do tipo \(tipo) com o mesmo identificador."
        case .referenciaQuebrada(let item):
            "A \(item) aponta para um item que não está no backup."
        case .bancoNaoVazio:
            "A importação só funciona com o app vazio (sem despesas, receitas, recorrências nem transferências), para não duplicar lançamentos."
        case .campoInvalido(let item):
            "A \(item) tem um campo inválido: nome ou descrição vazia, valor fora das regras, contas de origem e destino iguais, ou dia ou coordenada fora da faixa."
        }
    }
}
