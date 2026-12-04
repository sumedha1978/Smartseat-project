import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { Button } from "../../../components/ui/button";
import {
  ResponsiveContainer,
  LineChart,
  CartesianGrid,
  XAxis,
  YAxis,
  Tooltip,
  Legend,
  Line
} from "recharts";
import { TrendingUp, ChevronLeft, ChevronRight } from "lucide-react";

export default function ComfortUsageTrendCard({ data = [], offset = 0, onOffsetChange }) {
  return (
    <Card className="rounded-2xl">
      <CardHeader>
        <CardTitle className="text-base flex items-center justify-between flex-wrap gap-4 w-full">
          <div className="flex items-center gap-2">
            <TrendingUp className="h-4 w-4 text-primary-600" />
            Comfort System Usage Trend
          </div>
          {onOffsetChange && (
            <div className="flex items-center gap-2 bg-muted/50 p-1 rounded-md border">
              <Button 
                variant="ghost" 
                size="icon" 
                className="h-7 w-7"
                onClick={() => onOffsetChange(o => o + 1)}
              >
                <ChevronLeft className="h-4 w-4" />
              </Button>
              <div className="text-xs font-medium w-32 text-center text-muted-foreground whitespace-nowrap">
                {offset === 0 
                  ? "Current" 
                  : (function() {
                      const end = new Date();
                      end.setDate(end.getDate() - (offset * 42));
                      const start = new Date(end);
                      start.setDate(start.getDate() - 41);
                      return `${start.toLocaleDateString('en-IN', {month: 'short', day: 'numeric'})} - ${end.toLocaleDateString('en-IN', {month: 'short', day: 'numeric'})}`;
                    })()}
              </div>
              <Button 
                variant="ghost" 
                size="icon" 
                className="h-7 w-7"
                onClick={() => onOffsetChange(o => Math.max(0, o - 1))}
                disabled={offset === 0}
              >
                <ChevronRight className="h-4 w-4" />
              </Button>
            </div>
          )}
        </CardTitle>
        <p className="text-xs text-muted-foreground">
          Daily usage across fleet
        </p>
      </CardHeader>

      {/* ✅ Scrollable container (no brush) */}
      <CardContent className="overflow-x-auto">
        <div style={{ width: `${data.length * 60}px`, minWidth: "100%" }}>
          <ResponsiveContainer width="100%" height={300}>
            <LineChart data={data}>
              
              <CartesianGrid strokeDasharray="3 3" className="stroke-muted" />

              {/* ✅ Date axis */}
              <XAxis
                dataKey="date"
                stroke="var(--color-muted-foreground)"
                tick={{ fontSize: 12 }}
                interval="preserveStartEnd"
                tickFormatter={(value) =>
                  new Date(value).toLocaleDateString("en-IN", {
                    day: "2-digit",
                    month: "short"
                  })
                }
              />

              <YAxis
                stroke="var(--color-muted-foreground)"
                tick={{ fontSize: 12 }}
              />

           <Tooltip
  content={({ payload, label }) => {
    if (!payload) return null;

    const total = payload.reduce((sum, p) => sum + p.value, 0);

    return (
      <div className="p-2 rounded-lg bg-white shadow">
        <p className="text-xs">{label}</p>
        {payload.map((p, i) => (
          <p key={i} style={{ color: p.color }}>
            {p.name}: {p.value}
          </p>
        ))}
        <p className="font-semibold">Total: {total}</p>
      </div>
    );
  }}
/>

              <Legend />

              {/* ✅ Smooth lines */}
              <Line type="monotone" dataKey="heater" stroke="#f97316" strokeWidth={3} dot={false} name="Heater" />
              <Line type="monotone" dataKey="fan" stroke="#3b82f6" strokeWidth={3} dot={false} name="Fan" />
              <Line type="monotone" dataKey="lumbar" stroke="#14b8a6" strokeWidth={3} dot={false} name="Lumbar" />
              <Line type="monotone" dataKey="suspension" stroke="#8b5cf6" strokeWidth={3} dot={false} name="Suspension" />

            </LineChart>
          </ResponsiveContainer>
        </div>
      </CardContent>
    </Card>
  );
}