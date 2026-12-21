//
//  Importacao.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation

/// Leitura dos CSVs: pura, só Foundation, e por isso nonisolated (roda fora do
/// main thread). A gravação no banco fica em Importacao+Modelos, no MainActor.
nonisolated enum Importacao {
    typealias Registro = CSV.Registro
    
    nonisolated struct DespesaLida: Equatable, Sendable {
        var descricao: String
        var valor: Decimal
        var data: Date
        var formaPagamento: FormaPagamento
        var dataPagamento: Date?
        var categoria: String?
        var local: Local?
        var conta: ContaLida? = nil
    }
    
    nonisolated struct ReceitaLida: Equatable, Sendable {
        var descricao: String
        var valor: Decimal
        var data: Date
        var origem: OrigemReceita
        var dataRecebimento: Date?
        var conta: ContaLida? = nil
    }
    
    /// A conta como veio no arquivo: o nome e, quando a planilha tem, o tipo.
    nonisolated struct ContaLida: Equatable, Sendable {
        var nome: String
        var tipo: String?
    }
    
    nonisolated struct Lote: Equatable, Sendable {
        var despesas: [DespesaLida] = []
        var receitas: [ReceitaLida] = []
    }
    
    nonisolated enum Erro: Error, Equatable {
        case leitura(arquivo: String, CSV.ErroLeitura)
        case arquivoDesconhecido(String)
        case arquivoRepetido(String)
        case colunaFaltando(arquivo: String, coluna: String)
        case valorInvalido(arquivo: String, linha: Int, coluna: String, texto: String)
        case bancoNaoVazio
        case codificacao(arquivo: String)
    }
    
    /// Como os números e as datas vêm escritos no arquivo.
    private nonisolated enum Formato {
        /// O que a exportação grava: vírgula separa, ponto decimal, datas yyyy-MM-dd.
        case app
        /// O que o Excel em português grava: `;` separa, vírgula decimal, datas dd/MM/yyyy.
        /// O formato do app continua valendo onde não houver ambiguidade.
        case brasileiro
    }
    
    /// Lê os CSVs exportados, ou salvos pelo Excel em português. Cada arquivo é
    /// reconhecido pelo cabeçalho, não pelo nome, e tem o separador detectado.
    static func ler(_ arquivos: [(nome: String, texto: String)], fuso: TimeZone = .current) throws -> Lote {
        var lote = Lote()
        var jaLidos: Set<String> = []
        
        for (nome, texto) in arquivos {
            let separador = CSV.detectarSeparador(texto)
            let formato: Formato = separador == ";" ? .brasileiro : .app
            let registros: [CSV.Registro]
            
            do {
                registros = try CSV.lerRegistros(texto, separador: separador)
            } catch let erro as CSV.ErroLeitura {
                throw Erro.leitura(arquivo: nome, erro)
            }
            let tabela = Tabela(arquivo: nome, registros: registros)
            
            if tabela.tem("forma_pagamento") {
                guard jaLidos.insert("despesas").inserted else { throw Erro.arquivoRepetido(nome) }
                try tabela.exigirColunas("descricao", "valor", "data")
                lote.despesas = try tabela.registros.map { try despesa($0, tabela, fuso, formato) }
            } else if tabela.tem("origem") {
                guard jaLidos.insert("receitas").inserted else { throw Erro.arquivoRepetido(nome) }
                try tabela.exigirColunas("descricao", "valor", "data")
                lote.receitas = try tabela.registros.map { try receita($0, tabela, fuso, formato) }
            } else {
                throw Erro.arquivoDesconhecido(nome)
            }
        }
        return lote
    }
    
    /// Os bytes do arquivo como texto. Só UTF-8: é o que a exportação grava.
    static func texto(de dados: Data, arquivo: String) throws -> String {
        guard let texto = String(data: dados, encoding: .utf8) else {
            throw Erro.codificacao(arquivo: arquivo)
        }
        
        return texto
    }
    
    private static func despesa(_ registro: Registro, _ tabela: Tabela, _ fuso: TimeZone, _ formato: Formato) throws -> DespesaLida {
        var pagamento: Date?
        var local: Local?
        let textoLatitude = tabela.campo("latitude", registro)
        let textoLongitude = tabela.campo("longitude", registro)
        
        if !textoLatitude.isEmpty || !textoLongitude.isEmpty {
            let latitude = try tabela.valor("latitude", registro) {
                lerCoordenada($0, formato).flatMap {
                    (-90...90).contains($0) ? $0 : nil
                }
            }
            let longitude = try tabela.valor("longitude", registro) {
                lerCoordenada($0, formato).flatMap {
                    (-180...180).contains($0) ? $0 : nil
                }
            }
            local = Local(latitude: latitude,
                          longitude: longitude,
                          nome: textoLivre(tabela.campo("local", registro)))
        }
        
        if !tabela.campo("data_pagamento", registro).isEmpty {
            pagamento = try tabela.valor("data_pagamento", registro) { lerData($0, fuso, formato) }
        }
        
        return DespesaLida(
            descricao: try tabela.valor("descricao", registro, textoLivre),
            valor: try tabela.valor("valor", registro) { lerValor($0, formato) },
            data: try tabela.valor("data", registro) { lerData($0, fuso, formato) },
            formaPagamento: FormaPagamento(rawValue: tabela.campo("forma_pagamento", registro)) ?? .outro,
            dataPagamento: pagamento,
            categoria: textoLivre(tabela.campo("categoria", registro)),
            local: local,
            conta: conta(registro, tabela)
        )
    }
    
    private static func receita(_ registro: Registro, _ tabela: Tabela, _ fuso: TimeZone, _ formato: Formato) throws -> ReceitaLida {
        let data = try tabela.valor("data", registro) {
            lerData($0, fuso, formato)
        }
        
        var recebimento: Date?
        
        if !tabela.tem("data_recebimento") {
            recebimento = data
        } else if !tabela.campo("data_recebimento", registro).isEmpty {
            recebimento = try tabela.valor("data_recebimento", registro, {
                lerData($0, fuso, formato)
            })
        }
        
        return ReceitaLida(
            descricao: try tabela.valor("descricao", registro, textoLivre),
            valor: try tabela.valor("valor", registro) { lerValor($0, formato) },
            data: data,
            origem: OrigemReceita(rawValue: tabela.campo("origem", registro)) ?? .outra,
            dataRecebimento: recebimento,
            conta: conta(registro, tabela)
        )
    }
    
    // MARK: - Textos
    
    /// Texto livre do arquivo: sem espaços nas pontas e sem o apóstrofo que a
    /// exportação põe na frente do que pareceria fórmula. `nil` quando não sobra texto.
    private static func textoLivre(_ campo: String) -> String? {
        Busca.termo(CSV.semProtecao(campo.trimmingCharacters(in: .whitespacesAndNewlines)))
    }
    
    /// A conta do registro: `nil` sem nome. O tipo é opcional, porque uma planilha
    /// feita à mão costuma não ter a coluna.
    private static func conta(_ registro: Registro, _ tabela: Tabela) -> ContaLida? {
        guard let nome = textoLivre(tabela.campo("conta", registro)) else {
            return nil
        }
        
        return ContaLida(nome: nome, tipo: Busca.termo(tabela.campo("conta_tipo", registro)))
    }
    
    // MARK: - Datas
    
    /// yyyy-MM-dd sempre; dd/MM/yyyy também no formato brasileiro. Vira meio-dia
    /// no fuso: se o fuso do aparelho mudar, o dia não muda.
    private static func lerData(_ texto: String, _ fuso: TimeZone, _ formato: Formato) -> Date? {
        if let partes = texto.wholeMatch(of: #/([0-9]{4})-([0-9]{2})-([0-9]{2})/#) {
            return data(ano: partes.1, mes: partes.2, dia: partes.3, fuso)
        }
        
        if formato == .brasileiro,
           let partes = texto.wholeMatch(of: #/([0-9]{1,2})/([0-9]{1,2})/([0-9]{4})/#) {
            return data(ano: partes.3, mes: partes.2, dia: partes.1, fuso)
        }
        
        return nil
    }
    
    private static func data(ano: Substring, mes: Substring, dia: Substring, _ fuso: TimeZone) -> Date? {
        guard let ano = Int(ano), let mes = Int(mes), let dia = Int(dia) else {
            return nil
        }
        
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = fuso
        
        let componentes = DateComponents(year: ano, month: mes, day: dia, hour: 12)
        guard componentes.isValidDate(in: calendario) else {
            return nil
        }
        
        return calendario.date(from: componentes)
    }
    
    // MARK: - Valores
    
    /// Sempre maior que zero e com no máximo dois centavos. No formato brasileiro,
    /// a forma brasileira tem a preferência: "1.500" é mil e quinhentos; "230.50",
    /// que não tem essa forma, continua sendo lido como o app exporta.
    private static func lerValor(_ texto: String, _ formato: Formato) -> Decimal? {
        if formato == .brasileiro, let valor = lerValorBrasileiro(texto) {
            return valor
        }
        
        return lerValorDoApp(texto)
    }
    
    /// Só o formato que a exportação grava: ponto decimal, sem milhar nem símbolo.
    private static func lerValorDoApp(_ texto: String) -> Decimal? {
        guard texto.wholeMatch(of: #/[0-9]+(\.[0-9]{1,2})?/#) != nil,
              let valor = Decimal(string: texto, locale: Locale(identifier: "en_US_POSIX")),
              valor > 0 else {
            return nil
        }
        
        return valor
    }
    
    /// 230 · 230,5 · 230,50 · 1234,56 · 1.234,56, com ou sem "R$" na frente
    /// (como o Excel grava uma célula com formato de moeda).
    private static func lerValorBrasileiro(_ texto: String) -> Decimal? {
        var limpo = texto.trimmingCharacters(in: .whitespaces)
        
        if limpo.hasPrefix("R$") {
            limpo = String(limpo.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        }
        
        guard limpo.wholeMatch(of: #/([0-9]+|[0-9]{1,3}(\.[0-9]{3})+)(,[0-9]{1,2})?/#) != nil else {
            return nil
        }
        
        let normalizado = limpo
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")
        
        return lerValorDoApp(normalizado)
    }
    
    /// No formato brasileiro, a vírgula decimal vira ponto antes da conversão.
    private static func lerCoordenada(_ texto: String, _ formato: Formato) -> Double? {
        let normalizado = formato == .brasileiro
        ? texto.replacingOccurrences(of: ",", with: ".")
        : texto
        
        return Double(normalizado)
    }
    
    // MARK: - Tabela
    
    private nonisolated struct Tabela {
        let arquivo: String
        let colunas: [String: Int]
        let registros: [Registro]
        
        init(arquivo: String, registros lidos: [CSV.Registro]) {
            self.arquivo = arquivo
            let cabecalho = (lidos.first?.campos ?? []).map {
                $0.trimmingCharacters(in: .whitespaces).lowercased()
            }
            
            colunas = Dictionary(
                cabecalho.enumerated().map {
                    ($1, $0)
                },
                uniquingKeysWith: {
                    primeira, _ in primeira
                })
            
            registros = lidos.dropFirst().filter { $0.campos != [""] }       // linhas em branco
        }
        
        func tem(_ coluna: String) -> Bool {
            colunas[coluna] != nil
        }
        
        func exigirColunas(_ nomes: String...) throws {
            for nome in nomes where !tem(nome) {
                throw Erro.colunaFaltando(arquivo: arquivo, coluna: nome)
            }
        }
        
        func campo(_ coluna: String, _ registro: Registro) -> String {
            guard let indice = colunas[coluna], indice < registro.campos.count else {
                return ""
            }
            
            return registro.campos[indice]
        }
        
        func valor<T>(_ coluna: String, _ registro: Registro, _ converter: (String) -> T?) throws -> T {
            let texto = campo(coluna, registro)
            guard let valor = converter(texto) else {
                throw Erro.valorInvalido(arquivo: arquivo,
                                         linha: registro.linha,
                                         coluna: coluna,
                                         texto: texto)
            }
            
            return valor
        }
    }
}

nonisolated extension Importacao.Erro: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .leitura(let arquivo, .aspasNaoFechadas(let linha)):
            "\(arquivo): aspas abertas na linha \(linha) e nunca fechadas."
        case .leitura(let arquivo, .textoDepoisDasAspas(let linha)):
            "\(arquivo), linha \(linha): texto depois de um campo entre aspas."
        case .arquivoDesconhecido(let arquivo):
            "\(arquivo) não é um CSV de despesas nem de receitas. A primeira linha precisa ter os nomes das colunas, com “forma_pagamento” (despesas) ou “origem” (receitas). Exporte uma planilha pelo app para ver o modelo."
        case .arquivoRepetido(let arquivo):
            "\(arquivo): escolha no máximo um arquivo de despesas e um de receitas."
        case .colunaFaltando(let arquivo, let coluna):
            "\(arquivo): falta a coluna “\(coluna)”. A primeira linha precisa ter pelo menos descricao, valor e data."
        case .valorInvalido(let arquivo, let linha, let coluna, let texto):
            Self.valorInvalido(arquivo: arquivo, linha: linha, coluna: coluna, texto: texto)
        case .bancoNaoVazio:
            "A importação só funciona sem despesas, receitas, recorrências nem transferências, para não duplicar lançamentos."
        case .codificacao(let arquivo):
            "\(arquivo) não está em UTF-8, e os acentos ficariam errados. No Excel, salve com o tipo “CSV UTF-8”; no Numbers, exporte como CSV com a codificação Unicode (UTF-8)."
        }
    }
    
    /// Onde está o problema e, quando ajuda, como o campo deve ser escrito.
    private static func valorInvalido(arquivo: String, linha: Int, coluna: String, texto: String) -> String {
        let problema = texto.trimmingCharacters(in: .whitespaces).isEmpty
        ? "a coluna “\(coluna)” está vazia."
        : "“\(texto)” não é válido na coluna “\(coluna)”."
        
        return ["\(arquivo), linha \(linha): \(problema)", dica(coluna)]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
    
    /// A descrição não tem dica: ela só falha vazia, e a mensagem já diz isso.
    private static func dica(_ coluna: String) -> String {
        switch coluna {
        case "valor":
            "Use um número maior que zero com até duas casas decimais, como 230.50 (ou 230,50 numa planilha salva pelo Excel em português)."
        case "data", "data_pagamento", "data_recebimento":
            "Use datas como 2026-11-03 (ou 03/11/2026 numa planilha salva pelo Excel em português)."
        case "latitude", "longitude":
            "Preencha latitude (de -90 a 90) e longitude (de -180 a 180) juntas, ou deixe as duas vazias."
        default:
            ""
        }
    }
}
