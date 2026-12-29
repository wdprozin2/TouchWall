package br.touchwall
import org.junit.Test
import org.junit.Assert.*
class PointTest {
 @Test fun boundaries(){assertTrue(PointSample(0f,1f).valid());assertTrue(PointSample(1f,0f).valid())}
 @Test fun invalid(){for(x in listOf(-.01f,1.01f,Float.NaN,Float.POSITIVE_INFINITY))assertFalse(PointSample(x,.2f).valid())}
 @Test fun weak(){assertFalse(PointSample(.1f,.2f,.64f).valid())}
}
