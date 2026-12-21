//
//  SaldoWidget.swift
//  SaldoWidget
//
//  Created by Samuel on 07/11/26.
//
import SwiftUI
import SwiftData
import WidgetKit

// MARK: - Entrada

nonisolated struct EntradaSaldo: TimelineEntry {
    typealias Valores = SaldoDoMes
    
    let date: Date
    let mes: Date
    let valores: Valores?
    /// O banco não abriu ou a leitura falhou: diferente de um mês sem lançamentos.
    var falhou = false
}

// MARK: - Provedor

nonisolated struct ProvedorSaldo: TimelineProvider {
    func placeholder(in context: Context) -> EntradaSaldo {
        EntradaSaldo(date: .now,
                     mes: .now,
                     valores: .init(saldoPrevisto: 1234,
                                    saldoRealizado: 567,
                                    aPagar: 890,
                                    aReceber: 120)
        )
    }
    
    func getSnapshot(in context: Context, completion: @escaping @Sendable (EntradaSaldo) -> Void) {
        Task { @MainActor in
            completion(Self.entradaAtual())
        }
    }
    
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<EntradaSaldo>) -> Void) {
        Task { @MainActor in
            let entrada = Self.entradaAtual()
            let proximaMeiaNoite = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
            
            completion(Timeline(entries: [entrada],
                                policy: .after(proximaMeiaNoite)))
        }
    }
    
    @MainActor
    static func entradaAtual(agora: Date = .now) -> EntradaSaldo {
        let mes = Mes(contendo: agora)
        
        // O app ainda não criou o banco: não há lançamentos, e isso não é uma falha.
        guard !Banco.arquivosDoBanco.isEmpty else {
            return EntradaSaldo(date: agora, mes: mes.inicio, valores: nil)
        }
        
        switch SaldoDoMes.ler(mes: mes, hoje: agora) {
        case .valores(let valores):
            return EntradaSaldo(date: agora,
                                mes: mes.inicio,
                                valores: valores)
        case .vazio:
            return EntradaSaldo(date: agora,
                                mes: mes.inicio,
                                valores: nil)
        case .falhou:
            return EntradaSaldo(date: agora,
                                mes: mes.inicio,
                                valores: nil,
                                falhou: true)
        }
    }
}

struct SaldoWidgetView : View {
    @Environment(\.widgetFamily) private var familia
    let entrada: EntradaSaldo
    
    var body: some View {
        Group {
            if let valores = entrada.valores {
                if familia == .systemMedium {
                    medio(valores)
                } else {
                    pequeno(valores)
                }
            } else if entrada.falhou {
                aviso("Não foi possível ler os dados. Abra o app para conferir.")
            } else {
                aviso("Nenhum lançamento neste mês.")
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
    
    // MARK: - Layouts
    
    private func pequeno(_ valores: EntradaSaldo.Valores) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            mes
            saldoPrevisto(valores, fonte: .title3.bold())
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 0) {
                Text("A pagar")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                valor(valores.aPagar)
            }
        }
        .frame(maxWidth: .infinity,
               maxHeight: .infinity,
               alignment: .topLeading)
    }
    
    private func medio(_ valores: EntradaSaldo.Valores) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading) {
                mes
                Spacer(minLength: 0)
                saldoPrevisto(valores, fonte: .title2.bold())
            }
            .frame(maxWidth: .infinity,
                   maxHeight: .infinity,
                   alignment: .leading)
            
            Divider()
            
            VStack(spacing: 10) {
                linha("Saldo realizado", valores.saldoRealizado, destacarNegativo: true)
                linha("A pagar", valores.aPagar)
                linha("A receber", valores.aReceber)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    private func aviso(_ texto: String) -> some View {
        VStack(alignment: .leading) {
            mes
            Spacer(minLength: 0)
            Text(texto)
                .font(.footnote)
                .foregroundStyle(.secondary)
            
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity,
               maxHeight: .infinity,
               alignment: .topLeading)
    }
    
    // MARK: - Peças
    
    private var mes: some View {
        Text(entrada.mes, format: .dateTime.month(.wide).year())
            .font(.caption)
            .foregroundStyle(.secondary)
    }
    
    private func saldoPrevisto(_ valores: EntradaSaldo.Valores, fonte: Font) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Saldo previsto")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(valores.saldoPrevisto, format: .reais)
                .font(fonte)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(valores.saldoPrevisto < 0 ? .red : .primary)
                .privacySensitive()
        }
    }
    
    private func valor(_ quantia: Decimal, destacarNegativo: Bool = false) -> some View {
        Text(quantia, format: .reais)
            .font(.footnote.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(destacarNegativo && quantia < 0 ? .red : .primary)
            .privacySensitive()
    }
    
    private func linha(_ titulo: String, _ quantia: Decimal, destacarNegativo: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(titulo)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            valor(quantia, destacarNegativo: destacarNegativo)
        }
    }
}

// MARK: - Widget

struct SaldoWidget: Widget {
    let kind: String = "SaldoWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ProvedorSaldo()) { entrada in
            SaldoWidgetView(entrada: entrada)
        }
        .configurationDisplayName("Saldo do mês")
        .description("Saldo previsto do mês, com o que falta pagar e receber.")
        .supportedFamilies([.systemSmall,
                            .systemMedium])
    }
}

// MARK: - Previews

#Preview("Médio", as: .systemMedium) {
    SaldoWidget()
} timeline: {
    EntradaSaldo(date: .now, mes: .now,
                 valores: .init(saldoPrevisto: 3_284.10, saldoRealizado: -1_420, aPagar: 1_535.90, aReceber: 720))
    EntradaSaldo(date: .now, mes: .now, valores: nil)
}

#Preview("Pequeno", as: .systemSmall) {
    SaldoWidget()
} timeline: {
    EntradaSaldo(date: .now, mes: .now,
                 valores: .init(saldoPrevisto: 3_284.10, saldoRealizado: -1_420, aPagar: 1_535.90, aReceber: 720))
}
