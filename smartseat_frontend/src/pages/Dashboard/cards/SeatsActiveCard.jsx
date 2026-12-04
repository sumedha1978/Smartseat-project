import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { PieChart, Pie, Cell, Tooltip, ResponsiveContainer } from "recharts";

export default function SeatsActiveCard({ data }) {
  return (
    <Card className="rounded-2xl">
      <CardHeader>
        <CardTitle className="text-base">Seats Active</CardTitle>
      </CardHeader>

      <CardContent className="flex flex-col items-center">
        <ResponsiveContainer width="100%" height={200}>
          <PieChart>
            <Pie
              data={data}
              cx="50%"
              cy="50%"
              innerRadius={60}
              outerRadius={80}
              paddingAngle={0}
              dataKey="value"
            >
              {data.map((entry, index) => (
                <Cell key={index} fill={entry.fill} />
              ))}
            </Pie>
            <Tooltip />
          </PieChart>
        </ResponsiveContainer>

        <p className="text-foreground mt-2">{data[0].value}%</p>
        <p className="text-xs text-muted-foreground">
          148 of 152 ECUs online
        </p>
      </CardContent>
    </Card>
  );
}
