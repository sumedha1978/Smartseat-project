import { Card, CardContent } from "../../../components/ui/card";
import { ChevronRight } from "lucide-react";

export default function QuickNavCard({ label, subtitle, icon: Icon, color, onClick }) {
  return (
    <Card
      onClick={onClick}
      className={`cursor-pointer hover:shadow-xl hover:scale-105 transition-all duration-200 rounded-xl border-2 
      hover:border-primary-600 bg-gradient-to-br from-card to-${color}/10`}
    >
      <CardContent className="pt-6 pb-4">
        <div className="flex flex-col items-center text-center gap-3">
          <div className={`h-12 w-12 rounded-full bg-${color}-100 dark:bg-${color}-950/50 flex items-center justify-center`}>
            <Icon className={`h-6 w-6 text-${color}-600`} />
          </div>

          <div>
            <p className="text-sm text-foreground">{label}</p>
            <p className="text-xs text-muted-foreground mt-0.5">{subtitle}</p>
          </div>

          <ChevronRight className="h-4 w-4 text-muted-foreground" />
        </div>
      </CardContent>
    </Card>
  );
}
