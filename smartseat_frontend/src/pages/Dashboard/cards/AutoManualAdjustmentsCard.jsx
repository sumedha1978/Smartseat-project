import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { Sparkles } from "lucide-react";

export default function AutoManualAdjustmentsCard({ data }) {
  return (
    <Card className="rounded-2xl">
      <CardHeader>
        <CardTitle className="text-base flex items-center gap-2">
          <Sparkles className="h-4 w-4 text-primary-600" />
          Auto vs Manual Adjustments
        </CardTitle>
      </CardHeader>

      <CardContent>
        <div className="space-y-4">
          {data.map((item, idx) => (
            <div key={idx} className="space-y-2">
              <div className="flex justify-between text-xs">
                <span className="text-muted-foreground">{item.name}</span>
                <span className="text-foreground">{item.value}%</span>
              </div>

              {/* Progress bar */}
              <div className="h-3 rounded-full bg-muted overflow-hidden">
                <div
                  className="h-full rounded-full transition-all duration-500"
                  style={{
                    width: `${item.value}%`,
                    backgroundColor: item.color,
                  }}
                />
              </div>
            </div>
          ))}
        </div>
      </CardContent>
    </Card>
  );
}
