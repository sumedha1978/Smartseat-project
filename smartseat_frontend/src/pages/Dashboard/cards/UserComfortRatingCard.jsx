import { Card, CardHeader, CardContent, CardTitle } from "../../../components/ui/card";
import { Star } from "lucide-react";
import { Badge } from "../../../components/ui/badge";
import { cn } from "../../../components/ui/utils";

export default function UserComfortRatingCard({
  rating = 4.6,
  totalUsers = 248,
}) {
  return (
    <Card className="cursor-pointer rounded-2xl border border-gray-200 hover:shadow-lg transition-all duration-200">
      <CardHeader>
        <CardTitle className="text-base flex items-center gap-2">
          <Star className="h-4 w-4 text-yellow-600" />
          User Comfort Rating
        </CardTitle>
      </CardHeader>

      <CardContent className="flex flex-col items-center justify-center py-8">
        {/* Rating number */}
        <div className="flex items-center gap-2">
          <p className="text-foreground">{rating}</p>
          <span className="text-muted-foreground">/ 5.0</span>
        </div>

        {/* Stars */}
        <div className="flex items-center gap-1 mt-3">
          {Array.from({ length: 5 }).map((_, i) => (
            <Star
              key={i}
              className={cn(
                "h-6 w-6",
                i < Math.floor(rating)
                  ? "fill-yellow-500 text-yellow-500"
                  : i === Math.floor(rating)
                  ? "fill-yellow-500/50 text-yellow-500/50"
                  : "text-muted"
              )}
            />
          ))}
        </div>

        {/* Badge */}
        <Badge className="mt-4 bg-green-600">Excellent</Badge>

        {/* Extra Metadata */}
        <p className="text-xs text-muted-foreground mt-2">
          Based on {totalUsers} users
        </p>
        <p className="text-xs text-center text-muted-foreground mt-3 px-4">
          High satisfaction indicates optimal comfort settings and successful personalization
        </p>
      </CardContent>
    </Card>
  );
}
