import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { AlertTriangle } from "lucide-react";

export default function TopFaultTypesCard({ data }) {
  const total = data.reduce((sum, d) => sum + d.value, 0);

  return (
    <Card className="rounded-2xl lg:col-span-2">
      <CardHeader>
        <CardTitle className="text-base flex items-center gap-2">
          <AlertTriangle className="h-4 w-4 text-orange-600" />
          Top 5 Fault Types
        </CardTitle>
      </CardHeader>

      <CardContent>
        <div className="space-y-3">
          {data.map((fault, idx) => (
            <div key={idx} className="space-y-1.5">
              <div className="flex justify-between text-xs">
                <span className="text-muted-foreground">{fault.name}</span>
                <span className="text-foreground">{fault.value} issues</span>
              </div>

              <div className="h-2 rounded-full bg-muted overflow-hidden">
                <div
                  className="h-full rounded-full"
                  style={{
                    width: `${(fault.value / total) * 100}%`,
                    backgroundColor: fault.color,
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
