//
//  FlightTimeView.swift
//  FlightTimeCalculator
//
//  Created by Gregory Boyd on 10/24/24.
//

import SwiftUI

struct FlightTimeView: View {
    let flightTimes: FlightTimesViewModel

    var body: some View {
        Grid{
            GridRow{
                Text("")
                Text("PIC").font(.title2).foregroundStyle(Color("textColor"))
                Text("SIC").font(.title2).foregroundStyle(Color("textColor"))
                Text("Crew").font(.title2).foregroundStyle(Color("textColor"))
            }
            Divider()
            ForEach(Array(flightTimes.pilotTimes.enumerated()), id: \.element.id) { index, pilot in
                GridRow{
                    Text("Pilot \(index + 1):")
                        .font(.title2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                    Text(pilot.pic)
                        .font(.title3)
                        .foregroundStyle(Color("textColor"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                    Text(pilot.sic)
                        .font(.title3)
                        .foregroundStyle(Color("textColor"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                    Text(pilot.crew)
                        .font(.title3)
                        .foregroundStyle(Color("textColor"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                }
                .padding(10)
            }
            Divider()
        }
        .padding()
    }
}

#Preview {
    FlightTimeView(flightTimes: FlightTimesViewModel())
}
