import { Card, CardContent } from "../../../components/ui/card";

export default function MiniKpiCard({ title, value, icon: Icon, iconColorClass, bg }) {
  return (
    <Card className={`rounded-2xl bg-gradient-to-br from-card to-${bg}/10`}>
      <CardContent className="pt-6">
        <div className="flex items-center justify-between">
          <div>
            <p className="text-xs text-muted-foreground">{title}</p>
            <p className="text-foreground mt-1">{value}</p>
          </div>
          <Icon className={`h-8 w-8 ${iconColorClass}`} />
        </div>
      </CardContent>
    </Card>
  );
}
