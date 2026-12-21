//
//  GraficoEvolucaoView.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI
import Charts

/// Receitas e despesas de cada mês em barras lado a lado, e o saldo previsto em linha,
/// num eixo só (tudo em reais). Tocar ou arrastar mostra os valores do mês.
struct GraficoEvolucaoView: View {
    let pontos: [PontoMensal]
    
    @State private var selecao: Date?
    
    private var selecionado: PontoMensal? {
        guard let selecao else {
            return nil
        }
        
        return pontos.first {
            Calendar.current.isDate($0.mes, equalTo: selecao, toGranularity: .month)
        }
    }
    
    var body: some View {
        Chart {
            ForEach(pontos) { ponto in
                barra(ponto, serie: "Receitas", valor: ponto.receitas)
                barra(ponto, serie: "Despesas", valor: ponto.despesas)
                
                LineMark(x: .value("Mês", ponto.mes, unit: .month),
                         y: .value("Valor", Self.numero(ponto.saldo)))
                .foregroundStyle(by: .value("Série", "Saldo previsto"))
                .lineStyle(StrokeStyle(lineWidth: 2))
                
                PointMark(x: .value("Mês", ponto.mes, unit: .month),
                          y: .value("Valor", Self.numero(ponto.saldo)))
                .foregroundStyle(by: .value("Série", "Saldo previsto"))
                .symbolSize(40)
                .accessibilityLabel("Saldo previsto, \(ponto.mes.formatted(.dateTime.month(.wide)))")
                .accessibilityValue(ponto.saldo.formatted(.reais))
            }
            
            if let selecionado {
                RuleMark(x: .value("Mês", selecionado.mes, unit: .month))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .annotation(position: .top,
                                overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        DetalheDoMes(ponto: selecionado)
                    }
            }
        }
        .chartForegroundStyleScale([
            "Receitas": CoresGrafico.receitas,
            "Despesas": CoresGrafico.despesas,
            "Saldo previsto": Color.primary,
        ])
        .chartXSelection(value: $selecao)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) {
                AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { valor in
                AxisGridLine()
                    .foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let numero = valor.as(Double.self) {
                        Text(numero, format: .number.notation(.compactName))
                    }
                }
            }
        }
        .frame(height: 220)
    }
    
    private func barra(_ ponto: PontoMensal, serie: String, valor: Decimal) -> some ChartContent {
        BarMark(x: .value("Mês", ponto.mes, unit: .month),
                y: .value("Valor", Self.numero(valor)))
        .foregroundStyle(by: .value("Série", serie))
        .position(by: .value("Série", serie))
        .cornerRadius(3)
        .accessibilityLabel("\(serie), \(ponto.mes.formatted(.dateTime.month(.wide)))")
        .accessibilityValue(valor.formatted(.reais))
    }
    
    /// O gráfico desenha em Double; as contas continuam em Decimal.
    private static func numero(_ valor: Decimal) -> Double {
        NSDecimalNumber(decimal: valor).doubleValue
    }
}

/// O quadro que aparece ao tocar num mês. Os valores usam a cor do texto,
/// não a da série: a cor identifica a série no gráfico e na legenda.
private struct DetalheDoMes: View {
    let ponto: PontoMensal
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(ponto.mes, format: .dateTime.month(.wide).year())
                .font(.caption.bold())
            Text("Receitas: \(ponto.receitas.formatted(.reais))")
            Text("Despesas: \(ponto.despesas.formatted(.reais))")
            Text("Saldo: \(ponto.saldo.formatted(.reais))")
        }
        .font(.caption)
        .monospacedDigit()
        .padding(8)
        .background(.regularMaterial, in: .rect(cornerRadius: 8))
    }
}

#Preview {
    let meses = EvolucaoMensal.meses(terminandoEm: Mes(), quantidade: 6)
    let pontos = meses.enumerated().map { indice, mes in
        PontoMensal(mes: mes.inicio,
                    receitas: Decimal(7000 + indice * 150),
                    despesas: Decimal(indice == 3 ? 7600 : 5200 + indice * 200))
    }
    
    return List {
        GraficoEvolucaoView(pontos: pontos)
    }
}
