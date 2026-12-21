//
//  RascunhoDespesa.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData

struct RascunhoDespesa {
    var descricao: String
    var valor: Decimal?
    var data: Date
    var forma: FormaPagamento
    var paga: Bool
    var dataPagamento: Date
    var categoria: Categoria?
    var conta: Conta?
    var local: Local?
    var opcaoLembrete: Lembretes.Opcao
    var lembretePersonalizado: Date
    
    private let ehNova: Bool
    
    init(despesa: Despesa?, dataInicial: Date = .now, agora: Date = .now, calendario: Calendar = .current) {
        let vencimento = despesa?.data ?? dataInicial
        
        descricao = despesa?.descricao ?? ""
        valor = despesa?.valor
        data = vencimento
        forma = despesa?.formaPagamento ?? .pix
        paga = despesa?.paga ?? false
        dataPagamento = despesa?.dataPagamento ?? agora
        categoria = despesa?.categoria
        conta = despesa?.conta
        local = despesa?.local
        ehNova = despesa == nil
        
        opcaoLembrete = despesa.map {
            Lembretes.opcao(de: $0.lembrete,
                            vencimento: $0.data,
                            calendario: calendario)
        } ?? Lembretes.opcaoPadrao(para: vencimento,
                                   agora: agora,
                                   calendario: calendario)
        
        lembretePersonalizado = despesa?.lembrete
        ?? Lembretes.padrao(para: vencimento,
                            agora: agora,
                            calendario: calendario)
        ?? vencimento
    }
    
    var podeSalvar: Bool {
        Validacao.lancamento(descricao: descricao, valor: valor)
    }
    
    var valorComCasasDemais: Bool {
        Validacao.casasDemais(valor)
    }
    
    func lembrete(calendario: Calendar = .current) -> Date? {
        switch opcaoLembrete {
        case .nenhum:
            nil
        case .umDiaAntes, .noDia:
            Lembretes.data(para: data,
                           opcao: opcaoLembrete,
                           calendario: calendario)
        case .personalizado:
            lembretePersonalizado
        }
    }
    
    func vaiAvisar(calendario: Calendar = .current) -> Bool {
        !paga && lembrete(calendario: calendario) != nil
    }
    
    /// "Pago em" de uma despesa nova: a data dela, ou hoje se ela for futura.
    mutating func sugerirDataPagamento(agora: Date = .now) {
        dataPagamento = min(data, agora)
    }
    
    /// Despesa nova: "Pago em" acompanha a data, como "Recebida em" na receita.
    /// Na edição, o pagamento já é um fato gravado, e a data não mexe nele.
    mutating func acompanharData(agora: Date = .now) {
        guard ehNova else {
            return
        }
        
        sugerirDataPagamento(agora: agora)
    }
    
    @discardableResult
    func salvar(editando despesa: Despesa?, em contexto: ModelContext, agora: Date = .now, calendario: Calendar = .current) -> Despesa? {
        guard podeSalvar, let valor, let texto = Busca.termo(descricao) else {
            return nil
        }
        
        let pagamento = paga ? dataPagamento : nil
        let aviso = lembrete(calendario: calendario)
        let localLimpo = local.map {
            Local(latitude: $0.latitude,
                  longitude: $0.longitude,
                  nome: $0.nome.flatMap(Busca.termo))
        }
        
        guard let despesa else {
            return Despesa.registrar(descricao: texto,
                                     valor: valor,
                                     data: data,
                                     forma: forma,
                                     dataPagamento: pagamento,
                                     categoria: categoria,
                                     conta: conta,
                                     local: localLimpo,
                                     lembrete: aviso.map { .em($0) } ?? .nenhum,
                                     em: contexto,
                                     agora: agora,
                                     calendario: calendario)
        }
        
        despesa.descricao = texto
        despesa.valor = valor
        despesa.data = data
        despesa.formaPagamento = forma
        despesa.dataPagamento = pagamento
        despesa.categoria = categoria
        despesa.conta = conta
        despesa.local = localLimpo
        despesa.lembrete = aviso
        
        return despesa
    }
}
